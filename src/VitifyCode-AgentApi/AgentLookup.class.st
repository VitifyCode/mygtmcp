"
Finds things in the image for `AgentApi`'s lookups and writes the answers: one instance per call.

The queries answer methods and classes (`sendersOf:`, `implementorsOf:`, `referencesTo:`, `examplesFor:`, `classNamed:`); the `...ResultOf:` methods turn them into the `AgentResult` an agent reads: a header line with the count, then one `Class>>selector` line per method. The class summary is written by `AgentLookupClassSummary` and the context pack by `AgentLookupPack`.

A sender is a method that sends the selector; a method that only holds the symbol is not one. A reference is a method that names the class in its code. An unknown class is answered with the close class names (`unknownClassResult:`), not with an error.

`methodsWithLiteralIn:` is the one scan of the image the references and the pack are built on: about a quarter of a second for 470,000 methods.

Method lists have one order everywhere: methods of project packages first, then the rest, each group sorted by its `Class>>selector` line. `isProjectPackage:` says what a project package is.

A list that would not fit in `AgentResult maxTextSize` is shortened here, and its header says how many lines are shown, so an answer is never cut in the middle of a line.
"
Class {
	#name : 'AgentLookup',
	#superclass : 'Object',
	#instVars : [
		'projectFlags',
		'gtPackageNames'
	],
	#category : 'VitifyCode-AgentApi',
	#package : 'VitifyCode-AgentApi'
}

{ #category : 'queries' }
AgentLookup >> classNamed: aNameOrString [
	"The class or trait with that name, or nil. The name of a metaclass, Foo class, answers Foo."
	| name symbol global |
	name := aNameOrString asString trimBoth.
	(name endsWith: ' class') ifTrue: [ name := name allButLast: 6 ].
	symbol := Symbol findInterned: name.
	symbol ifNil: [ ^ nil ].
	global := Smalltalk globals at: symbol ifAbsent: [ nil ].
	^ (global notNil and: [ global isBehavior ]) ifTrue: [ global ] ifFalse: [ nil ]
]

{ #category : 'answers' }
AgentLookup >> classSummaryResultOf: aClassName [
	"What AgentApi>>classSummaryOf: answers"
	| class |
	class := self classNamed: aClassName.
	class ifNil: [ ^ self unknownClassResult: aClassName ].
	^ AgentResult text: ((AgentLookupClassSummary of: class) textWithin: AgentResult maxTextSize)
]

{ #category : 'queries' }
AgentLookup >> closeClassNamesTo: aString [
	"At most five class names that look like aString, the closest first: for a name that was misspelt.
	Only names with the same first letter are compared, to keep it quick."
	| target first scored |
	target := aString asString trimBoth.
	target isEmpty ifTrue: [ ^ #() ].
	first := target first asLowercase.
	scored := OrderedCollection new.
	Smalltalk globals classNames do: [ :each |
		each first asLowercase = first ifTrue: [
			| score |
			score := each alike: target.
			score * 3 >= (target size * 2) ifTrue: [ scored add: each asString -> score ] ] ].
	scored sort: [ :a :b | a value > b value or: [ a value = b value and: [ a key <= b key ] ] ].
	^ (scored first: (scored size min: 5)) collect: [ :each | each key ] as: Array
]

{ #category : 'answers' }
AgentLookup >> contextResultFor: aClassName depth: anInteger [
	"What AgentApi>>contextFor:depth: answers"
	| class |
	(anInteger isInteger and: [ anInteger > 0 ]) ifFalse: [
		^ AgentResult error: 'the depth must be a positive integer, not ' , anInteger printString ].
	class := self classNamed: aClassName.
	class ifNil: [ ^ self unknownClassResult: aClassName ].
	^ AgentResult text: (AgentLookupPack lookup: self subject: class depth: anInteger) text
]

{ #category : 'queries' }
AgentLookup >> examplesFor: aClass [
	"The gtExample methods that refer to aClass by name, in the one order"
	^ (self referencesTo: aClass) select: [ :each | each hasPragmaNamed: #gtExample ]
]

{ #category : 'answers' }
AgentLookup >> examplesResultOf: aClassName [
	"What AgentApi>>examplesFor: answers"
	| class methods |
	class := self classNamed: aClassName.
	class ifNil: [ ^ self unknownClassResult: aClassName ].
	methods := self examplesFor: class.
	methods isEmpty ifTrue: [
		^ AgentResult text: 'examples for ' , class name , ': 0 (no gtExample refers to it)' ].
	^ self
		resultTitled: 'examples for ' , class name
		methods: methods
		limit: methods size
]

{ #category : 'private' }
AgentLookup >> gtPackageNames [
	"The names of the packages GT's own baseline loads, as GT lists them. Empty where GT cannot say."
	^ gtPackageNames ifNil: [
		gtPackageNames := [ ((Smalltalk globals at: #BaselineOfGToolkit) gtRlAllValidRPackages
			collect: [ :each | each name asString ]) asSet ]
			on: Error
			do: [ :error | error return: Set new ] ]
]

{ #category : 'queries' }
AgentLookup >> implementorsOf: aSelector [
	"The methods named aSelector, one per implementing class, in the one order"
	| symbol found |
	symbol := self selectorNamed: aSelector.
	symbol ifNil: [ ^ #() ].
	found := OrderedCollection new.
	Smalltalk globals allBehaviorsDo: [ :each |
		(each includesSelector: symbol) ifTrue: [ found add: each >> symbol ] ].
	^ self sortedMethods: found
]

{ #category : 'answers' }
AgentLookup >> implementorsResultOf: aSelector [
	"What AgentApi>>implementorsOf: answers"
	| methods |
	methods := self implementorsOf: aSelector.
	^ self
		resultTitled: 'implementors of #' , aSelector asString
		methods: methods
		limit: (methods size max: 1)
]

{ #category : 'initialization' }
AgentLookup >> initialize [
	super initialize.
	projectFlags := Dictionary new
]

{ #category : 'private' }
AgentLookup >> isDistributionPackage: aPackage [
	"Whether aPackage came with GT or Pharo: see isProjectPackage:"
	| name |
	name := aPackage name asString.
	(name beginsWith: 'BaselineOf') ifTrue: [ ^ true ].
	(self gtPackageNames includes: name) ifTrue: [ ^ true ].
	^ aPackage methods anySatisfy: [ :each |
		(SourceFiles fileIndexFromSourcePointer: each sourcePointer) = 1 ]
]

{ #category : 'project packages' }
AgentLookup >> isProjectPackage: aPackage [
	"Whether aPackage is outside the GT and Pharo distribution, which is what makes it a project package.
	A package is part of the distribution when one of these holds:
	- GT's baseline loads it (BaselineOfGToolkit gtRlAllValidRPackages),
	- one of its methods has its source in the Pharo sources file, where only what Pharo ships is,
	- it holds a baseline (its name starts with BaselineOf).
	Iceberg is not asked, so the answer is the same whether or not a repository is registered with it."
	aPackage ifNil: [ ^ false ].
	^ projectFlags
		at: aPackage name
		ifAbsentPut: [ (self isDistributionPackage: aPackage) not ]
]

{ #category : 'writing' }
AgentLookup >> labelOf: aMethod [
	"The line that names a method: Class>>selector, or Class class>>selector"
	^ aMethod methodClass name , '>>' , aMethod selector
]

{ #category : 'private' }
AgentLookup >> literalsOf: aCompiledCode in: aSet do: aBlock [
	"Evaluate aBlock with each literal of a method that is in aSet, going into its blocks.
	The last literals are left out: they name the method and its class, or for a block its method."
	| last |
	last := aCompiledCode numLiterals - (aCompiledCode isCompiledMethod ifTrue: [ 2 ] ifFalse: [ 1 ]).
	1 to: last do: [ :index |
		| literal |
		literal := aCompiledCode literalAt: index.
		(aSet includes: literal)
			ifTrue: [ aBlock value: literal ]
			ifFalse: [ literal class == CompiledBlock ifTrue: [ self literalsOf: literal in: aSet do: aBlock ] ] ]
]

{ #category : 'queries' }
AgentLookup >> methodsWithLiteralIn: aSet [
	"One scan of every method in the image: a dictionary from each literal of aSet that is used, a selector or the binding of a class, to the methods that hold it.
	aSet is an IdentitySet. A method that holds a selector may only mention it: ask sendsSelector: to know."
	| result |
	result := IdentityDictionary new.
	Smalltalk globals allBehaviorsDo: [ :behavior |
		behavior methodsDo: [ :method |
			self literalsOf: method in: aSet do: [ :literal |
				(result at: literal ifAbsentPut: [ IdentitySet new ]) add: method ] ] ].
	^ result
]

{ #category : 'answers' }
AgentLookup >> referencesResultOf: aClassName [
	"What AgentApi>>referencesTo: answers"
	| class methods |
	class := self classNamed: aClassName.
	class ifNil: [ ^ self unknownClassResult: aClassName ].
	methods := self referencesTo: class.
	^ self
		resultTitled: 'references to ' , class name
		methods: methods
		limit: (methods size max: 1)
]

{ #category : 'queries' }
AgentLookup >> referencesTo: aClass [
	"The methods that refer to aClass by name, in the one order"
	| binding |
	binding := aClass instanceSide binding.
	^ self sortedMethods: ((self methodsWithLiteralIn: (IdentitySet with: binding)) at: binding ifAbsent: [ #() ])
]

{ #category : 'writing' }
AgentLookup >> resultTitled: aTitle methods: methods limit: anInteger [
	"A header with the count, then at most anInteger Class>>selector lines, fewer if they would not fit in one answer"
	| labels budget used shown |
	labels := methods collect: [ :each | self labelOf: each ] as: Array.
	budget := AgentResult maxTextSize - aTitle size - 100.
	used := 0.
	shown := 0.
	[ shown < labels size
		and: [ shown < anInteger
		and: [ used + (labels at: shown + 1) size + 1 <= budget ] ] ]
		whileTrue: [
			shown := shown + 1.
			used := used + (labels at: shown) size + 1 ].
	^ AgentResult text: (String streamContents: [ :stream |
		stream nextPutAll: aTitle; nextPutAll: ': '; print: labels size.
		shown < labels size ifTrue: [
			stream nextPutAll: ', showing the first '; print: shown; nextPutAll: ' (project packages first)' ].
		1 to: shown do: [ :index | stream lf; nextPutAll: (labels at: index) ] ])
]

{ #category : 'queries' }
AgentLookup >> selectorNamed: aSelectorOrString [
	"The symbol, or nil when the image has no such symbol, in which case nobody sends or implements it"
	^ Symbol findInterned: aSelectorOrString asString
]

{ #category : 'queries' }
AgentLookup >> sendersOf: aSelector [
	"The methods that send aSelector, in the one order. A method that only mentions the symbol is not a sender."
	| symbol |
	symbol := self selectorNamed: aSelector.
	symbol ifNil: [ ^ #() ].
	^ self sortedMethods: ((SystemNavigation default allSendersOf: symbol)
		select: [ :each | each isCompiledMethod and: [ each sendsSelector: symbol ] ])
]

{ #category : 'answers' }
AgentLookup >> sendersResultOf: aSelector limit: anInteger [
	"What AgentApi>>sendersOf:limit: answers"
	(anInteger isInteger and: [ anInteger > 0 ]) ifFalse: [
		^ AgentResult error: 'the limit must be a positive integer, not ' , anInteger printString ].
	^ self
		resultTitled: 'senders of #' , aSelector asString
		methods: (self sendersOf: aSelector)
		limit: anInteger
]

{ #category : 'writing' }
AgentLookup >> sortedMethods: methods [
	"Methods of project packages first, then the rest, each group sorted by its line"
	| keyed |
	keyed := methods
		collect: [ :each | {(self isProjectPackage: each package) ifTrue: [ 0 ] ifFalse: [ 1 ]. self labelOf: each. each} ]
		as: Array.
	keyed sort: [ :a :b | a first < b first or: [ a first = b first and: [ a second <= b second ] ] ].
	^ keyed collect: [ :each | each last ]
]

{ #category : 'answers' }
AgentLookup >> unknownClassResult: aClassName [
	"What a lookup answers for a class that does not exist: the close names, as an answer and not as an error"
	| close |
	close := self closeClassNamesTo: aClassName.
	^ AgentResult text: (String streamContents: [ :stream |
		stream nextPutAll: 'no class named '; nextPutAll: aClassName asString trimBoth.
		close isEmpty ifFalse: [
			stream nextPutAll: '. Close names: '.
			close do: [ :each | stream nextPutAll: each ] separatedBy: [ stream nextPutAll: ', ' ] ] ])
]

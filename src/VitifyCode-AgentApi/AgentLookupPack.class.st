"
Builds the context pack of one class: what `AgentApi>>contextFor:depth:` answers, so that one call replaces a chain of lookups.

The pack is a header line and sections (`AgentLookupSection`), in this order:
- `class`: name, superclass, package, comment, variables, subclasses.
- `methods`: the source of every method, class side first.
- `referenced by`: the methods that refer to the class by name.
- `senders of its selectors`: for each selector the class defines, how many methods send it and the first three. The likely callers come first: methods of the class, of its superclasses and subclasses, and of the classes that refer to it. Then project packages, then the rest. The selectors the virtual machine treats specially (`size`, `do:`, `=`) are sent everywhere and are named, not searched.
- `examples`: the gtExamples that refer to the class.
- `collaborators`: the classes it uses (the classes its methods refer to, and its superclass unless that is Object) and the classes that use it (those whose methods refer to it, and its subclasses).
- `collaborators at distance N`, from depth 2: the summary (`AgentLookupClassSummary`) of each collaborator that is in a project package. Distance 1 is the collaborators of the class, distance 2 theirs, and so on up to the depth less one. Classes of GT and Pharo are named in `collaborators`, never summarised.

A pack goes no deeper than `maxDepth`. The image is scanned once for the class, and once more for each distance beyond the first.
"
Class {
	#name : 'AgentLookupPack',
	#superclass : 'Object',
	#instVars : [
		'lookup',
		'subject',
		'depth',
		'asked',
		'found',
		'referrers',
		'sections'
	],
	#category : 'VitifyCode-AgentApi',
	#package : 'VitifyCode-AgentApi'
}

{ #category : 'instance creation' }
AgentLookupPack class >> lookup: aLookup subject: aClass depth: anInteger [
	"A pack for aClass that summarises its collaborators up to a distance of anInteger less one"
	^ self new setLookup: aLookup subject: aClass instanceSide depth: anInteger
]

{ #category : 'building' }
AgentLookupPack >> build [
	"Scan the image for the class and make the sections"
	found := lookup methodsWithLiteralIn: self literalsOfInterest.
	referrers := lookup sortedMethods: (found at: subject binding ifAbsent: [ #() ]).
	sections := OrderedCollection new.
	sections
		add: self classSection;
		add: self methodsSection;
		add: self referencedBySection;
		add: self sendersSection;
		add: self examplesSection;
		add: self collaboratorsSection.
	self collaboratorLevels doWithIndex: [ :classes :distance |
		sections add: (self summariesSectionOf: classes distance: distance) ]
]

{ #category : 'sections' }
AgentLookupPack >> classSection [
	^ AgentLookupSection
		titled: 'class'
		text: (String lf join: (AgentLookupClassSummary of: subject) headerLines)
]

{ #category : 'collaborators' }
AgentLookupPack >> collaboratorLevels [
	"For each distance below the depth, the classes of project packages first met at that distance, sorted"
	| seen levels current |
	seen := IdentitySet with: subject.
	levels := OrderedCollection new.
	current := Array with: subject.
	1 to: depth - 1 do: [ :distance |
		| next |
		next := self sortedClasses: ((self collaboratorsOfAll: current) select: [ :each |
			(seen includes: each) not and: [ lookup isProjectPackage: each package ] ]).
		seen addAll: next.
		levels add: next.
		current := next ].
	^ levels
]

{ #category : 'collaborators' }
AgentLookupPack >> collaboratorsOfAll: classes [
	"The classes that those classes use or are used by"
	| result |
	result := IdentitySet new.
	classes do: [ :each |
		result addAll: (self usesOf: each).
		result addAll: each subclasses ].
	(self referrersOfAll: classes) do: [ :each | result add: each methodClass instanceSide ].
	^ result
]

{ #category : 'sections' }
AgentLookupPack >> collaboratorsSection [
	| usedBy |
	usedBy := IdentitySet new.
	usedBy addAll: subject subclasses.
	referrers do: [ :each | usedBy add: each methodClass instanceSide ].
	usedBy remove: subject ifAbsent: [  ].
	^ AgentLookupSection
		titled: 'collaborators'
		text: 'uses: ' , (self namesOf: (self usesOf: subject)) , String lf , 'used by: ' , (self namesOf: usedBy)
]

{ #category : 'sections' }
AgentLookupPack >> examplesSection [
	| examples |
	examples := referrers select: [ :each | each hasPragmaNamed: #gtExample ].
	^ AgentLookupSection
		titled: 'examples (' , examples size printString , ')'
		text: (examples isEmpty
			ifTrue: [ 'none: no gtExample refers to it' ]
			ifFalse: [ self linesOf: examples ])
]

{ #category : 'sections' }
AgentLookupPack >> likelyClasses [
	"The classes whose methods are the likely callers of the class: its hierarchy and the classes that refer to it"
	| classes |
	classes := IdentitySet new.
	classes addAll: subject withAllSuperclasses; addAll: subject allSubclasses.
	classes remove: Object ifAbsent: [  ]; remove: ProtoObject ifAbsent: [  ].
	classes add: subject.
	referrers do: [ :each | classes add: each methodClass instanceSide ].
	^ classes
]

{ #category : 'writing' }
AgentLookupPack >> linesOf: methods [
	"One Class>>selector line per method, thirty at most, then how many more there are"
	| labels shown |
	labels := methods collect: [ :each | lookup labelOf: each ] as: Array.
	shown := labels first: (labels size min: 30).
	^ (String lf join: shown) , (labels size > shown size
		ifTrue: [ String lf , 'and ' , (labels size - shown size) printString , ' more' ]
		ifFalse: [ '' ])
]

{ #category : 'building' }
AgentLookupPack >> literalsOfInterest [
	"What the image is scanned for: the class itself and the selectors it defines, less the special ones"
	| literals |
	literals := IdentitySet with: subject binding.
	self selectors do: [ :each |
		(Smalltalk specialSelectors includes: each) ifFalse: [ literals add: each ] ].
	^ literals
]

{ #category : 'accessing' }
AgentLookupPack >> maxDepth [
	"The deepest a pack goes: collaborators are summarised up to a distance of two"
	^ 3
]

{ #category : 'sections' }
AgentLookupPack >> methodsSection [
	| methods |
	methods := ((AgentResult sortedLines: subject class selectors) collect: [ :each | subject class >> each asSymbol ])
		, ((AgentResult sortedLines: subject selectors) collect: [ :each | subject >> each asSymbol ]).
	^ AgentLookupSection
		titled: 'methods (' , methods size printString , ')'
		text: (String lf , String lf join: (methods collect: [ :each |
			(lookup labelOf: each) , String lf , (String lf join: (each sourceCode ifNil: [ '(no source)' ]) lines) ]))
]

{ #category : 'writing' }
AgentLookupPack >> namesOf: classes [
	"The names of the classes on one line, project packages first, thirty at most, then how many more there are"
	| names shown |
	classes isEmpty ifTrue: [ ^ 'none' ].
	names := (self sortedClasses: classes) collect: [ :each | each name asString ].
	shown := names first: (names size min: 30).
	^ (', ' join: shown) , (names size > shown size
		ifTrue: [ ' and ' , (names size - shown size) printString , ' more' ]
		ifFalse: [ '' ])
]

{ #category : 'sections' }
AgentLookupPack >> referencedBySection [
	^ AgentLookupSection
		titled: 'referenced by (' , referrers size printString , ')'
		text: (referrers isEmpty
			ifTrue: [ 'none: no method refers to it by name' ]
			ifFalse: [ self linesOf: referrers ])
]

{ #category : 'collaborators' }
AgentLookupPack >> referrersOfAll: classes [
	"The methods that refer to any of those classes by name: one more scan of the image, except for the class of the pack"
	| bindings result |
	classes isEmpty ifTrue: [ ^ #() ].
	(classes size = 1 and: [ classes anyOne == subject ]) ifTrue: [ ^ referrers ].
	bindings := IdentitySet new.
	classes do: [ :each | bindings add: each binding ].
	result := IdentitySet new.
	(lookup methodsWithLiteralIn: bindings) do: [ :each | result addAll: each ].
	^ result
]

{ #category : 'accessing' }
AgentLookupPack >> selectors [
	"The selectors the class defines on either side, sorted"
	| all |
	all := Set new.
	all addAll: subject selectors; addAll: subject class selectors.
	^ (AgentResult sortedLines: all) collect: [ :each | each asSymbol ]
]

{ #category : 'sections' }
AgentLookupPack >> senderLineOf: aSelector likely: classes [
	"The selector, how many methods send it, and the first three of them, likely callers first"
	| senders sorted ordered shown |
	senders := (found at: aSelector ifAbsent: [ #() ]) select: [ :each | each sendsSelector: aSelector ].
	senders isEmpty ifTrue: [ ^ aSelector , ' (0)' ].
	sorted := lookup sortedMethods: senders.
	ordered := (sorted select: [ :each | classes includes: each methodClass instanceSide ])
		, (sorted reject: [ :each | classes includes: each methodClass instanceSide ]).
	shown := ordered first: (ordered size min: 3).
	^ aSelector , ' (' , ordered size printString , '): '
		, (', ' join: (shown collect: [ :each | lookup labelOf: each ]))
		, (ordered size > shown size
			ifTrue: [ ' and ' , (ordered size - shown size) printString , ' more' ]
			ifFalse: [ '' ])
]

{ #category : 'sections' }
AgentLookupPack >> sendersSection [
	| likely lines skipped |
	likely := self likelyClasses.
	lines := OrderedCollection new.
	skipped := OrderedCollection new.
	self selectors do: [ :each |
		(Smalltalk specialSelectors includes: each)
			ifTrue: [ skipped add: each ]
			ifFalse: [ lines add: (self senderLineOf: each likely: likely) ] ].
	skipped ifNotEmpty: [ lines add: 'not searched, sent everywhere: ' , (' ' join: skipped) ].
	^ AgentLookupSection
		titled: 'senders of its selectors (likely callers first)'
		text: (String lf join: lines)
]

{ #category : 'private' }
AgentLookupPack >> setLookup: aLookup subject: aClass depth: anInteger [
	lookup := aLookup.
	subject := aClass.
	asked := anInteger.
	depth := anInteger min: self maxDepth
]

{ #category : 'writing' }
AgentLookupPack >> sortedClasses: classes [
	"Classes of project packages first, then the rest, each group sorted by name"
	| keyed |
	keyed := classes
		collect: [ :each | {(lookup isProjectPackage: each package) ifTrue: [ 0 ] ifFalse: [ 1 ]. each name asString. each} ]
		as: Array.
	keyed sort: [ :a :b | a first < b first or: [ a first = b first and: [ a second <= b second ] ] ].
	^ keyed collect: [ :each | each last ]
]

{ #category : 'sections' }
AgentLookupPack >> summariesSectionOf: classes distance: anInteger [
	"The summary of each collaborator at that distance, twelve at most, then the names of the others"
	| shown text |
	shown := classes first: (classes size min: 12).
	text := String lf , String lf join: (shown collect: [ :each | (AgentLookupClassSummary of: each) text ]).
	classes size > shown size ifTrue: [
		text := text , String lf , String lf , 'not summarised: ' , (self namesOf: (classes allButFirst: shown size)) ].
	^ AgentLookupSection
		titled: 'collaborators at distance ' , anInteger printString , ' (' , classes size printString , ')'
		text: text
]

{ #category : 'writing' }
AgentLookupPack >> text [
	"The whole pack: the header line, then every section"
	self build.
	^ String streamContents: [ :stream |
		stream nextPutAll: 'context for '; nextPutAll: subject name; nextPutAll: ', depth '; print: depth.
		asked > depth ifTrue: [
			stream nextPutAll: ' (asked for '; print: asked; nextPutAll: ', a pack goes no deeper than '; print: depth; nextPut: $) ].
		sections do: [ :each | each writeOn: stream ] ]
]

{ #category : 'collaborators' }
AgentLookupPack >> usesOf: aClass [
	"The classes the methods of aClass refer to, and its superclass unless that is Object"
	| classes |
	classes := IdentitySet new.
	aClass methods , aClass class methods do: [ :method |
		method referencedClasses do: [ :each | classes add: each instanceSide ] ].
	(aClass superclass isNil or: [ aClass superclass == Object or: [ aClass superclass == ProtoObject ] ])
		ifFalse: [ classes add: aClass superclass ].
	classes remove: aClass ifAbsent: [  ].
	^ classes
]

"
Builds the context pack of one class: what `AgentApi>>contextFor:depth:` answers, so that one call replaces a chain of lookups.

The pack is a header line and sections (`AgentLookupSection`), in this order:
- `class`: name, superclass, package, comment, variables, subclasses.
- `methods`: the source of every method, class side first.
- `referenced by`: the methods that refer to the class by name.
- `senders of its selectors`: for each selector the class defines, how many methods send it and the first three. The likely callers come first: methods of the class, of its superclasses and subclasses, and of the classes that refer to it. Then project packages, then the rest. The selectors the virtual machine treats specially (`size`, `do:`, `=`) are sent everywhere and are named, not searched.
- `examples`: the gtExamples that refer to the class.
- `collaborators`: the classes it uses (the classes its methods refer to, and its superclass unless that is Object) and the classes that use it (those whose methods refer to it, and its subclasses).
- `collaborators at distance N`, from depth 2: the summary (`AgentLookupClassSummary`) of each collaborator that is in a project package, the classes of the package of the class first. Distance 1 is the collaborators of the class, distance 2 theirs, and so on up to the depth less one. Classes of GT and Pharo are named in `collaborators`, never summarised.

A pack goes no deeper than `maxDepth`. The image is scanned once for the class, and once more for each distance beyond the first.

## The size budget

A pack is at most `maxSize` characters, by default `AgentResult maxTextSize`. When it is too big, `reductions` are applied in order until it fits, and the pack ends with a section `cut to fit N characters` with one line for each that was applied. The order is what an agent can best do without first:
1. Summaries of the farthest collaborators: method names only, then left out one at a time from the end. Then the next farthest, down to distance 2.
2. The source of the methods: names and line counts are kept.
3. Summaries of the collaborators at distance 1, the same way.
4. The callers in the senders section: counts are kept.
5. The line counts of the methods: names are kept.
6. The lists of referring methods, examples and collaborators: the first ones are kept.
7. The senders counts and the method names beyond the first ones.
Should it still not fit, the sections are cut where the budget ends, and the last section says so.
"
Class {
	#name : 'AgentLookupPack',
	#superclass : 'Object',
	#instVars : [
		'lookup',
		'subject',
		'depth',
		'asked',
		'maxSize',
		'found',
		'referrers',
		'examples',
		'summary',
		'senders',
		'levels',
		'shown',
		'namesOnly',
		'sections',
		'methodsSection',
		'referencedBySection',
		'sendersSection',
		'examplesSection',
		'collaboratorsSection',
		'levelSections',
		'cuts'
	],
	#category : 'VitifyCode-AgentApi',
	#package : 'VitifyCode-AgentApi'
}

{ #category : 'instance creation' }
AgentLookupPack class >> lookup: aLookup subject: aClass depth: anInteger [
	"A pack for aClass that summarises its collaborators up to a distance of anInteger less one"
	^ self new setLookup: aLookup subject: aClass instanceSide depth: anInteger
]

{ #category : 'writing' }
AgentLookupPack >> body [
	"The header line and every section as they stand"
	^ String streamContents: [ :stream |
		stream nextPutAll: 'context for '; nextPutAll: subject name; nextPutAll: ', depth '; print: depth.
		asked > depth ifTrue: [
			stream nextPutAll: ' (asked for '; print: asked; nextPutAll: ', a pack goes no deeper than '; print: depth; nextPut: $) ].
		sections do: [ :each | each writeOn: stream ] ]
]

{ #category : 'building' }
AgentLookupPack >> build [
	"Scan the image for the class and make the sections, each as long as it can be"
	found := lookup methodsWithLiteralIn: self literalsOfInterest.
	referrers := lookup sortedMethods: (found at: subject binding ifAbsent: [ #() ]).
	examples := referrers select: [ :each | each hasPragmaNamed: #gtExample ].
	summary := AgentLookupClassSummary of: subject.
	senders := self sendersOfSelectors.
	levels := self collaboratorLevels asArray.
	shown := levels collect: [ :each | each size min: self maxSummaries ].
	namesOnly := levels collect: [ :each | false ].
	cuts := OrderedCollection new.
	methodsSection := AgentLookupSection
		titled: 'methods (' , self methods size printString , ')'
		text: self sourceText.
	referencedBySection := AgentLookupSection
		titled: 'referenced by (' , referrers size printString , ')'
		text: (referrers isEmpty
			ifTrue: [ 'none: no method refers to it by name' ]
			ifFalse: [ self linesOf: referrers upTo: 30 ]).
	sendersSection := AgentLookupSection
		titled: 'senders of its selectors (likely callers first)'
		text: self sendersText.
	examplesSection := AgentLookupSection
		titled: 'examples (' , examples size printString , ')'
		text: (examples isEmpty
			ifTrue: [ 'none: no gtExample refers to it' ]
			ifFalse: [ self linesOf: examples upTo: 30 ]).
	collaboratorsSection := AgentLookupSection titled: 'collaborators' text: (self collaboratorsTextUpTo: 30).
	levelSections := (1 to: levels size) collect: [ :distance |
		AgentLookupSection
			titled: 'collaborators at distance ' , distance printString , ' (' , (levels at: distance) size printString , ')'
			text: (self summariesTextAt: distance) ].
	sections := OrderedCollection new.
	sections
		add: (AgentLookupSection titled: 'class' text: (String lf join: summary headerLines));
		add: methodsSection;
		add: referencedBySection;
		add: sendersSection;
		add: examplesSection;
		add: collaboratorsSection;
		addAll: levelSections
]

{ #category : 'collaborators' }
AgentLookupPack >> collaboratorLevels [
	"For each distance below the depth, the classes of project packages first met at that distance, sorted"
	| seen result current |
	seen := IdentitySet with: subject.
	result := OrderedCollection new.
	current := Array with: subject.
	1 to: depth - 1 do: [ :distance |
		| next |
		next := self sortedClasses: ((self collaboratorsOfAll: current) select: [ :each |
			(seen includes: each) not and: [ lookup isProjectPackage: each package ] ]).
		seen addAll: next.
		result add: next.
		current := next ].
	^ result
]

{ #category : 'collaborators' }
AgentLookupPack >> collaboratorsOfAll: classes [
	"The classes that those classes use or are used by. A class that only refers to them from its examples or tests is not one: it is listed under examples, and summarising it would spend the pack on the tests about the code instead of the code"
	| result |
	result := IdentitySet new.
	classes do: [ :each |
		result addAll: (self usesOf: each).
		result addAll: each subclasses ].
	(self referrersOfAll: classes) do: [ :each |
		(self isExampleOrTest: each) ifFalse: [ result add: each methodClass instanceSide ] ].
	^ result
]

{ #category : 'sections' }
AgentLookupPack >> collaboratorsTextUpTo: anInteger [
	"The classes the class uses and those that use it, at most anInteger names each"
	| usedBy |
	usedBy := IdentitySet new.
	usedBy addAll: subject subclasses.
	referrers do: [ :each | usedBy add: each methodClass instanceSide ].
	usedBy remove: subject ifAbsent: [  ].
	^ 'uses: ' , (self namesOf: (self usesOf: subject) upTo: anInteger) , String lf , 'used by: '
		, (self namesOf: usedBy upTo: anInteger)
]

{ #category : 'writing' }
AgentLookupPack >> currentText [
	"The pack as it stands, within the budget: when the reductions were not enough, the sections are cut where the budget ends and the last line says so"
	| body tail note |
	body := self body.
	tail := self cutsText.
	body size + tail size <= maxSize ifTrue: [ ^ body , tail ].
	cuts isEmpty ifTrue: [ tail := String lf , '== cut to fit ' , maxSize printString , ' characters ==' ].
	note := String lf , 'the sections above: cut where the budget ends'.
	^ (body first: (maxSize - tail size - note size max: 0)) , tail , note
]

{ #category : 'size budget' }
AgentLookupPack >> cutListsTo: anInteger [
	"Keep the first lines of the lists of referring methods and examples, and the first names of the collaborators"
	| before |
	before := self textSize.
	referrers size > anInteger ifTrue: [ referencedBySection text: (self linesOf: referrers upTo: anInteger) ].
	examples size > anInteger ifTrue: [ examplesSection text: (self linesOf: examples upTo: anInteger) ].
	collaboratorsSection text: (self collaboratorsTextUpTo: anInteger * 2).
	self textSize < before ifTrue: [
		cuts add: 'referenced by, examples, collaborators: the first ones only, the counts are whole' ]
]

{ #category : 'size budget' }
AgentLookupPack >> cutMethodsToFirstNames [
	"Keep the first method names of each side"
	| max |
	max := summary maxNames.
	(subject selectors size > max or: [ subject class selectors size > max ]) ifFalse: [ ^ self ].
	methodsSection text: (String lf join: (summary methodNamesOf: subject class titled: 'class methods' upTo: max)
		, (summary methodNamesOf: subject titled: 'instance methods' upTo: max)).
	cuts add: 'methods: the first ' , max printString , ' names of each side only'
]

{ #category : 'size budget' }
AgentLookupPack >> cutMethodsToNames [
	"Leave out the line counts of the methods, keep their names"
	self methods isEmpty ifTrue: [ ^ self ].
	methodsSection text: (String lf join: (summary methodNamesOf: subject class titled: 'class methods' upTo: SmallInteger maxVal)
		, (summary methodNamesOf: subject titled: 'instance methods' upTo: SmallInteger maxVal)).
	cuts add: 'methods: names only, no line counts'
]

{ #category : 'size budget' }
AgentLookupPack >> cutSendersToCounts [
	"Leave out the callers, keep how many there are for each selector"
	(senders anySatisfy: [ :each | each value key > 0 ]) ifFalse: [ ^ self ].
	sendersSection text: (self sendersCountsTextUpTo: SmallInteger maxVal).
	cuts add: 'senders: counts only, the callers are left out'
]

{ #category : 'size budget' }
AgentLookupPack >> cutSendersToFirstCounts [
	"Keep the counts of the first selectors"
	(senders count: [ :each | each value key > 0 ]) > self maxCounts ifFalse: [ ^ self ].
	sendersSection text: (self sendersCountsTextUpTo: self maxCounts).
	cuts add: 'senders: the counts of the first ' , self maxCounts printString , ' selectors only'
]

{ #category : 'size budget' }
AgentLookupPack >> cutSourceToLineCounts [
	"Leave out the source of the methods, keep their names and line counts"
	self methods isEmpty ifTrue: [ ^ self ].
	methodsSection text: (String lf join: (summary methodLinesOf: subject class titled: 'class methods')
		, (summary methodLinesOf: subject titled: 'instance methods')).
	cuts add: 'methods: source left out, names and line counts kept'
]

{ #category : 'size budget' }
AgentLookupPack >> cutSummariesAt: aDistance [
	"Leave out the summaries at that distance one at a time, from the last, until the pack fits or none is left. The classes stay named."
	| before note |
	before := shown at: aDistance.
	[ self fits not and: [ (shown at: aDistance) > 0 ] ] whileTrue: [
		note ifNotNil: [ cuts removeLast ].
		shown at: aDistance put: (shown at: aDistance) - 1.
		(levelSections at: aDistance) text: (self summariesTextAt: aDistance).
		note := 'collaborators at distance ' , aDistance printString , ': '
			, (before - (shown at: aDistance)) printString , ' of ' , before printString
			, ' summaries left out, the classes are named'.
		cuts add: note ]
]

{ #category : 'size budget' }
AgentLookupPack >> cutSummariesToNamesAt: aDistance [
	"Leave out the line counts in the summaries at that distance, keep the method names"
	(shown at: aDistance) = 0 ifTrue: [ ^ self ].
	namesOnly at: aDistance put: true.
	(levelSections at: aDistance) text: (self summariesTextAt: aDistance).
	cuts add: 'collaborators at distance ' , aDistance printString , ': method names only, no line counts'
]

{ #category : 'writing' }
AgentLookupPack >> cutsText [
	"The last section: one line for each reduction that was applied; empty when nothing was cut"
	cuts isEmpty ifTrue: [ ^ '' ].
	^ String streamContents: [ :stream |
		stream lf; nextPutAll: '== cut to fit '; print: maxSize; nextPutAll: ' characters =='.
		cuts do: [ :each | stream lf; nextPutAll: each ] ]
]

{ #category : 'size budget' }
AgentLookupPack >> fits [
	"Whether the pack as it stands is within the budget"
	^ self textSize <= maxSize
]

{ #category : 'writing' }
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
AgentLookupPack >> linesOf: aCollection upTo: anInteger [
	"One Class>>selector line per method, anInteger at most, then how many more there are"
	| labels visible |
	labels := aCollection collect: [ :each | lookup labelOf: each ] as: Array.
	visible := labels first: (labels size min: anInteger).
	^ (String lf join: visible) , (labels size > visible size
		ifTrue: [ String lf , 'and ' , (labels size - visible size) printString , ' more' ]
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
AgentLookupPack >> maxCounts [
	"How many senders counts the shortest senders section keeps"
	^ 40
]

{ #category : 'accessing' }
AgentLookupPack >> maxDepth [
	"The deepest a pack goes: collaborators are summarised up to a distance of two"
	^ 3
]

{ #category : 'accessing' }
AgentLookupPack >> maxSize [
	"The budget of the pack, in characters"
	^ maxSize
]

{ #category : 'accessing' }
AgentLookupPack >> maxSize: anInteger [
	"Make the pack fit in anInteger characters instead of AgentResult maxTextSize"
	maxSize := anInteger
]

{ #category : 'accessing' }
AgentLookupPack >> maxSummaries [
	"How many collaborators are summarised at one distance; the others are named"
	^ 12
]

{ #category : 'accessing' }
AgentLookupPack >> methods [
	"The methods of the class, class side first, each side sorted by selector"
	^ ((AgentResult sortedLines: subject class selectors) collect: [ :each | subject class >> each asSymbol ])
		, ((AgentResult sortedLines: subject selectors) collect: [ :each | subject >> each asSymbol ])
]

{ #category : 'writing' }
AgentLookupPack >> namesOf: classes upTo: anInteger [
	"The names of the classes on one line, in the order of sortedClasses:, anInteger at most, then how many more there are"
	| names visible |
	classes isEmpty ifTrue: [ ^ 'none' ].
	names := (self sortedClasses: classes) collect: [ :each | each name asString ].
	visible := names first: (names size min: anInteger).
	^ (', ' join: visible) , (names size > visible size
		ifTrue: [ ' and ' , (names size - visible size) printString , ' more' ]
		ifFalse: [ '' ])
]

{ #category : 'size budget' }
AgentLookupPack >> reductions [
	"What to cut when the pack is too big, in the order it is cut: one block for each step"
	| steps |
	steps := OrderedCollection new.
	levels size to: 2 by: -1 do: [ :distance |
		steps
			add: [ self cutSummariesToNamesAt: distance ];
			add: [ self cutSummariesAt: distance ] ].
	steps add: [ self cutSourceToLineCounts ].
	levels isEmpty ifFalse: [
		steps
			add: [ self cutSummariesToNamesAt: 1 ];
			add: [ self cutSummariesAt: 1 ] ].
	steps
		add: [ self cutSendersToCounts ];
		add: [ self cutMethodsToNames ];
		add: [ self cutListsTo: 5 ];
		add: [ self cutSendersToFirstCounts ];
		add: [ self cutMethodsToFirstNames ].
	^ steps
]

{ #category : 'collaborators' }
AgentLookupPack >> isExampleOrTest: aMethod [
	"A gtExample, or a method of a TestCase"
	^ (aMethod hasPragmaNamed: #gtExample) or: [ aMethod methodClass instanceSide inheritsFrom: TestCase ]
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

{ #category : 'writing' }
AgentLookupPack >> sendersCountsTextUpTo: anInteger [
	"The senders section without the callers: how many methods send each selector, for at most anInteger selectors"
	| sent visible lines |
	sent := senders select: [ :each | each value key > 0 ].
	visible := sent first: (sent size min: anInteger).
	lines := OrderedCollection new.
	visible ifNotEmpty: [
		lines add: 'counts: ' , (', ' join: (visible collect: [ :each | each key , ' ' , each value key printString ]))
			, (sent size > visible size
				ifTrue: [ ' and ' , (sent size - visible size) printString , ' more selectors' ]
				ifFalse: [ '' ]) ].
	lines addAll: self sendersFootLines.
	^ String lf join: lines
]

{ #category : 'writing' }
AgentLookupPack >> sendersFootLines [
	"The lines that end the senders section: the selectors nobody sends, and the special ones that were not searched"
	| lines unsent special |
	lines := OrderedCollection new.
	unsent := (senders select: [ :each | each value key = 0 ]) collect: [ :each | each key ].
	special := self selectors select: [ :each | Smalltalk specialSelectors includes: each ].
	unsent ifNotEmpty: [
		lines add: 'no sender found: ' , (unsent size <= 10
			ifTrue: [ ' ' join: unsent ]
			ifFalse: [ unsent size printString , ' selectors, all but those above' ]) ].
	special ifNotEmpty: [ lines add: 'not searched, sent everywhere: ' , (' ' join: special) ].
	^ lines
]

{ #category : 'building' }
AgentLookupPack >> sendersOfSelectors [
	"For each selector of the class that was searched, in order: selector -> (how many methods send it -> the first three, likely callers first)"
	| likely |
	likely := self likelyClasses.
	^ (self selectors reject: [ :each | Smalltalk specialSelectors includes: each ]) collect: [ :selector |
		| all first remaining |
		all := (found at: selector ifAbsent: [ #() ]) select: [ :each | each sendsSelector: selector ].
		first := OrderedCollection new.
		remaining := all asArray.
		{[ :each | likely includes: each methodClass instanceSide ].
		[ :each | lookup isProjectPackage: each package ].
		[ :each | true ]} do: [ :test |
			first size < 3 ifTrue: [
				| group |
				group := lookup sortedMethods: (remaining select: test).
				remaining := remaining reject: test.
				first addAll: (group first: (3 - first size min: group size)) ] ].
		selector -> (all size -> (first collect: [ :each | lookup labelOf: each ] as: Array)) ]
]

{ #category : 'writing' }
AgentLookupPack >> sendersText [
	"The senders section in full: one line for each selector that is sent, with the count and the first three callers"
	| lines |
	lines := OrderedCollection new.
	senders do: [ :each |
		| count labels |
		count := each value key.
		labels := each value value.
		count > 0 ifTrue: [
			lines add: each key , ' (' , count printString , '): ' , (', ' join: labels)
				, (count > labels size
					ifTrue: [ ' and ' , (count - labels size) printString , ' more' ]
					ifFalse: [ '' ]) ] ].
	lines addAll: self sendersFootLines.
	^ String lf join: lines
]

{ #category : 'private' }
AgentLookupPack >> setLookup: aLookup subject: aClass depth: anInteger [
	lookup := aLookup.
	subject := aClass.
	asked := anInteger.
	depth := anInteger min: self maxDepth.
	maxSize := AgentResult maxTextSize
]

{ #category : 'writing' }
AgentLookupPack >> sortedClasses: classes [
	"Classes of the package of the class first, then of the other project packages, then the rest, each group sorted by name"
	| keyed |
	keyed := classes
		collect: [ :each |
			{each package == subject package
				ifTrue: [ 0 ]
				ifFalse: [ (lookup isProjectPackage: each package) ifTrue: [ 1 ] ifFalse: [ 2 ] ].
			each name asString.
			each} ]
		as: Array.
	keyed sort: [ :a :b | a first < b first or: [ a first = b first and: [ a second <= b second ] ] ].
	^ keyed collect: [ :each | each last ]
]

{ #category : 'writing' }
AgentLookupPack >> sourceText [
	"The source of every method under its Class>>selector line, a blank line between two methods"
	^ String lf , String lf join: (self methods collect: [ :each |
		(lookup labelOf: each) , String lf , (String lf join: (each sourceCode ifNil: [ '(no source)' ]) lines) ])
]

{ #category : 'writing' }
AgentLookupPack >> summariesTextAt: aDistance [
	"The summaries of the first collaborators at that distance, as many as are still shown, then the names of the others"
	| classes count parts |
	classes := levels at: aDistance.
	count := shown at: aDistance.
	parts := ((classes first: count) collect: [ :each |
		| block |
		block := (AgentLookupClassSummary of: each) maxCommentSize: 200; yourself.
		(namesOnly at: aDistance) ifTrue: [ block textWithNames ] ifFalse: [ block text ] ]) asOrderedCollection.
	classes size > count ifTrue: [
		parts add: 'not summarised: ' , (self namesOf: (classes allButFirst: count) upTo: 30) ].
	^ String lf , String lf join: parts
]

{ #category : 'writing' }
AgentLookupPack >> text [
	"The whole pack, within the budget: built, then cut step by step until it fits"
	self build.
	self reductions do: [ :each | self fits ifFalse: [ each value ] ].
	^ self currentText
]

{ #category : 'size budget' }
AgentLookupPack >> textSize [
	"The size of the pack as it stands, before any cut where the budget ends"
	^ self body size + self cutsText size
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

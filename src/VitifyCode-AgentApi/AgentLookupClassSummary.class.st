"
Writes the compact block that describes one class for an agent: its name, superclass, package, comment on one line, variables, subclasses, then the methods of each side, sorted, each with the number of lines of its source.

`AgentLookupClassSummary of: aClass` makes one; `text` is the block. A comment longer than `maxCommentSize` is cut and says so. Lines that would be empty (no variables, no subclasses, no methods on a side) are left out.

For a class too big for one answer there are two shorter blocks: `textWithNames` lists the method names of each side on one line, without line counts, and `textWithNamesUpTo:` lists only the first names. `textWithin:` answers the longest of the three that fits and ends with a line that says what was cut.
"
Class {
	#name : 'AgentLookupClassSummary',
	#superclass : 'Object',
	#instVars : [
		'subject',
		'maxCommentSize'
	],
	#category : 'VitifyCode-AgentApi',
	#package : 'VitifyCode-AgentApi'
}

{ #category : 'instance creation' }
AgentLookupClassSummary class >> of: aClass [
	"A summary of aClass; a metaclass is summarised as its class"
	^ self new setSubject: aClass instanceSide
]

{ #category : 'writing' }
AgentLookupClassSummary >> commentLine [
	"The class comment on one line, cut at maxCommentSize"
	| flat max |
	subject hasComment ifFalse: [ ^ 'comment: none' ].
	flat := ' ' join: subject comment asString substrings.
	max := self maxCommentSize.
	flat size <= max ifTrue: [ ^ 'comment: ' , flat ].
	^ 'comment: ' , (flat first: max) , ' [comment cut: ' , max printString , ' of '
		, flat size printString , ' characters]'
]

{ #category : 'writing' }
AgentLookupClassSummary >> headerLines [
	"The lines before the methods"
	| lines subclasses |
	lines := OrderedCollection new.
	lines add: subject name asString.
	lines add: 'superclass: ' , (subject superclass ifNil: [ 'nil' ] ifNotNil: [ :class | class name ]).
	lines add: 'package: ' , subject package name.
	lines add: self commentLine.
	subject instVarNames ifNotEmpty: [ :names | lines add: 'instance variables: ' , (' ' join: names) ].
	subject classVarNames ifNotEmpty: [ :names |
		lines add: 'class variables: ' , (' ' join: (AgentResult sortedLines: names)) ].
	subject class instVarNames ifNotEmpty: [ :names |
		lines add: 'class instance variables: ' , (' ' join: names) ].
	subclasses := AgentResult sortedLines: (subject subclasses collect: [ :each | each name ]).
	subclasses ifNotEmpty: [
		lines add: 'subclasses: ' , (', ' join: (subclasses first: (subclasses size min: 10)))
			, (subclasses size > 10
				ifTrue: [ ' and ' , (subclasses size - 10) printString , ' more' ]
				ifFalse: [ '' ]) ].
	^ lines
]

{ #category : 'writing' }
AgentLookupClassSummary >> lineCountOf: aMethod [
	"The size of a method as an agent reads it: 1 line, 6 lines"
	| count |
	count := (aMethod sourceCode ifNil: [ '' ]) lineCount.
	^ count = 1 ifTrue: [ '1 line' ] ifFalse: [ count printString , ' lines' ]
]

{ #category : 'accessing' }
AgentLookupClassSummary >> maxCommentSize [
	"Characters of the class comment a summary keeps: 400 unless told otherwise"
	^ maxCommentSize ifNil: [ 400 ]
]

{ #category : 'accessing' }
AgentLookupClassSummary >> maxCommentSize: anInteger [
	"Keep that many characters of the class comment"
	maxCommentSize := anInteger
]

{ #category : 'accessing' }
AgentLookupClassSummary >> maxNames [
	"How many method names of each side the shortest block keeps"
	^ 60
]

{ #category : 'writing' }
AgentLookupClassSummary >> methodLinesOf: aBehavior titled: aTitle [
	"A title with the count, then one indented line per method with its size; nothing for a side without methods"
	| selectors |
	selectors := AgentResult sortedLines: aBehavior selectors.
	selectors isEmpty ifTrue: [ ^ #() ].
	^ {aTitle , ' (' , selectors size printString , '):'}
		, (selectors collect: [ :each |
			'  ' , each , ' (' , (self lineCountOf: aBehavior >> each asSymbol) , ')' ])
]

{ #category : 'writing' }
AgentLookupClassSummary >> methodNamesOf: aBehavior titled: aTitle upTo: anInteger [
	"One line with the count and the method names, at most anInteger of them; nothing for a side without methods"
	| selectors |
	selectors := AgentResult sortedLines: aBehavior selectors.
	selectors isEmpty ifTrue: [ ^ #() ].
	selectors size <= anInteger ifTrue: [
		^ {aTitle , ' (' , selectors size printString , '), names only: ' , (' ' join: selectors)} ].
	^ {aTitle , ' (' , selectors size printString , '), first ' , anInteger printString , ' names: '
		, (' ' join: (selectors first: anInteger))}
]

{ #category : 'private' }
AgentLookupClassSummary >> setSubject: aClass [
	subject := aClass
]

{ #category : 'accessing' }
AgentLookupClassSummary >> subject [
	"The class this summary describes"
	^ subject
]

{ #category : 'writing' }
AgentLookupClassSummary >> text [
	"The whole block: the header lines, then the methods of the class side and of the instance side"
	^ String lf join: self headerLines asArray
		, (self methodLinesOf: subject class titled: 'class methods')
		, (self methodLinesOf: subject titled: 'instance methods')
]

{ #category : 'writing' }
AgentLookupClassSummary >> textWithNames [
	"The block with the method names of each side on one line, without line counts"
	^ self textWithNamesUpTo: SmallInteger maxVal
]

{ #category : 'writing' }
AgentLookupClassSummary >> textWithNamesUpTo: anInteger [
	"The block with at most anInteger method names of each side on one line"
	^ String lf join: self headerLines asArray
		, (self methodNamesOf: subject class titled: 'class methods' upTo: anInteger)
		, (self methodNamesOf: subject titled: 'instance methods' upTo: anInteger)
]

{ #category : 'writing' }
AgentLookupClassSummary >> textWithin: anInteger [
	"The longest block that fits in anInteger characters: with line counts, else names only, else the first names. A shorter block ends with a line that says what was cut."
	| candidate |
	candidate := self text.
	candidate size <= anInteger ifTrue: [ ^ candidate ].
	candidate := self textWithNames , String lf , '[cut to fit ' , anInteger printString
		, ' characters: method names only, no line counts]'.
	candidate size <= anInteger ifTrue: [ ^ candidate ].
	^ (self textWithNamesUpTo: self maxNames) , String lf , '[cut to fit ' , anInteger printString
		, ' characters: the first ' , self maxNames printString , ' method names of each side only]'
]

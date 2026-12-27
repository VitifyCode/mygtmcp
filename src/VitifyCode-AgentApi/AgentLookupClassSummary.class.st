"
Writes the compact block that describes one class for an agent: its name, superclass, package, comment on one line, variables, subclasses, then the methods of each side, sorted, each with the number of lines of its source.

`AgentLookupClassSummary of: aClass` makes one; `text` is the block. A comment longer than `maxCommentSize` is cut and says so. Lines that would be empty (no variables, no subclasses, no methods on a side) are left out.
"
Class {
	#name : 'AgentLookupClassSummary',
	#superclass : 'Object',
	#instVars : [
		'subject'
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
	"Characters of the class comment a summary keeps"
	^ 400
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

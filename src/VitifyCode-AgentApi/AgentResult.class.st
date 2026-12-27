"
What every `AgentApi` call answers, and what the agent reads: a text, whether it is an error, and whether it was cut.

- `AgentResult text: aString` for an answer, `AgentResult error: aString` for a failure.
- A text longer than `AgentResult maxTextSize` is cut to that size, ends with `AgentResult truncationMark`, and answers true to `truncated`. An agent that sees the mark should ask for less (a limit, a smaller depth).
- `AgentResult sortedLines: aCollection` turns strings or symbols into a sorted array of strings, so the same answer always reads the same.
- `AgentResult notImplemented: aSelector` is what a contract shell answers.
"
Class {
	#name : 'AgentResult',
	#superclass : 'Object',
	#instVars : [
		'text',
		'isError',
		'truncated'
	],
	#category : 'VitifyCode-AgentApi',
	#package : 'VitifyCode-AgentApi'
}

{ #category : 'instance creation' }
AgentResult class >> error: aString [
	^ (self text: aString) beError
]

{ #category : 'accessing' }
AgentResult class >> maxTextSize [
	"Characters. One cap for every answer, so an agent's context is never flooded."
	^ 8000
]

{ #category : 'instance creation' }
AgentResult class >> notImplemented: aSelector [
	^ self error: 'not implemented: ', aSelector
]

{ #category : 'utilities' }
AgentResult class >> sortedLines: aCollection [
	^ (aCollection collect: [ :each | each asString ] as: Array) sort
]

{ #category : 'instance creation' }
AgentResult class >> text: aString [
	^ self new setText: aString
]

{ #category : 'accessing' }
AgentResult class >> truncationMark [
	^ String lf, '[truncated: ask for less]'
]

{ #category : 'private' }
AgentResult >> beError [
	isError := true
]

{ #category : 'initialization' }
AgentResult >> initialize [
	super initialize.
	text := ''.
	isError := false.
	truncated := false
]

{ #category : 'testing' }
AgentResult >> isError [
	^ isError
]

{ #category : 'printing' }
AgentResult >> printOn: aStream [
	super printOn: aStream.
	aStream nextPutAll: (isError ifTrue: [ ' error: ' ] ifFalse: [ ': ' ]); print: (text first: (text size min: 60))
]

{ #category : 'private' }
AgentResult >> setText: aString [
	| max mark |
	max := self class maxTextSize.
	aString size <= max ifTrue: [ text := aString. ^ self ].
	mark := self class truncationMark.
	text := (aString first: max - mark size), mark.
	truncated := true
]

{ #category : 'accessing' }
AgentResult >> text [
	^ text
]

{ #category : 'testing' }
AgentResult >> truncated [
	^ truncated
]

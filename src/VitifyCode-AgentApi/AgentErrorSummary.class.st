"
Turns an exception or a failed example into a short text an agent can act on: what failed, where in our code, and what to look at.

- `AgentErrorSummary fromException: anException` must be sent while the exception is being handled (inside the `on:do:` block): everything is read from the exception at that moment and kept as strings, so the summary holds no context, no receiver and nothing of the UI.
- `errorClassName`, `messageText` and `receiverText` say what failed. The receiver's printString is cut to `receiverTextLimit` characters, on one line.
- `fromExampleResult:` and `asAgentText` are still the contract shell.
"
Class {
	#name : 'AgentErrorSummary',
	#superclass : 'Object',
	#instVars : [
		'source',
		'errorClassName',
		'messageText',
		'receiverText'
	],
	#category : 'VitifyCode-AgentApi',
	#package : 'VitifyCode-AgentApi'
}

{ #category : 'instance creation' }
AgentErrorSummary class >> fromExampleResult: anExampleResult [
	^ self new setSource: anExampleResult
]

{ #category : 'instance creation' }
AgentErrorSummary class >> fromException: anException [
	"Send this inside the handler block: the stack is gone once the handler returns"
	^ self new setException: anException
]

{ #category : 'accessing' }
AgentErrorSummary class >> receiverTextLimit [
	"Characters kept of the receiver's printString"
	^ 80
]

{ #category : 'converting' }
AgentErrorSummary >> asAgentText [
	^ (AgentResult notImplemented: #asAgentText) text
]

{ #category : 'accessing' }
AgentErrorSummary >> errorClassName [
	"The name of the exception's class, for example 'ZeroDivide'"
	^ errorClassName
]

{ #category : 'initialization' }
AgentErrorSummary >> initialize [
	super initialize.
	errorClassName := ''.
	messageText := ''.
	receiverText := ''
]

{ #category : 'accessing' }
AgentErrorSummary >> messageText [
	"The exception's own message on one line, empty when it has none"
	^ messageText
]

{ #category : 'private' }
AgentErrorSummary >> oneLine: aString upTo: anInteger [
	"aString with every run of separators as one space, cut to anInteger characters ending with '...'"
	| line |
	line := (aString substrings: Character separators) inject: '' into: [ :all :each |
		all isEmpty ifTrue: [ each ] ifFalse: [ all , ' ' , each ] ].
	^ line size <= anInteger
		ifTrue: [ line ]
		ifFalse: [ (line first: anInteger - 3) , '...' ]
]

{ #category : 'private' }
AgentErrorSummary >> printStringOf: anObject [
	"A printOn: that fails must not hide the error being summarised"
	^ [ anObject printString ]
		on: Error
		do: [ :error | 'an instance of ' , anObject class name , ' (its printString fails)' ]
]

{ #category : 'accessing' }
AgentErrorSummary >> receiverText [
	"The printString of the object the failing message was sent to, on one line, at most receiverTextLimit characters"
	^ receiverText
]

{ #category : 'private' }
AgentErrorSummary >> setException: anException [
	errorClassName := anException class name asString.
	messageText := self oneLine: (anException messageText ifNil: [ '' ]) asString upTo: 200.
	receiverText := self
		oneLine: (self printStringOf: ([ anException receiver ] on: Error do: [ :error | nil ]))
		upTo: self class receiverTextLimit
]

{ #category : 'private' }
AgentErrorSummary >> setSource: anObject [
	source := anObject
]

"
Turns an exception or a failed example into a short text an agent can act on: what failed, where in our code, and what to look at.

This is the contract shell. `fromException:` and `fromExampleResult:` keep what they are given, and `asAgentText` says it is not implemented. The examples that describe a good summary are written with the implementation.
"
Class {
	#name : 'AgentErrorSummary',
	#superclass : 'Object',
	#instVars : [
		'source'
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
	^ self new setSource: anException
]

{ #category : 'converting' }
AgentErrorSummary >> asAgentText [
	^ (AgentResult notImplemented: #asAgentText) text
]

{ #category : 'private' }
AgentErrorSummary >> setSource: anObject [
	source := anObject
]

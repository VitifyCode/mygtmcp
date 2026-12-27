"
Evaluates one Smalltalk script for an agent and answers an `AgentResult`. It is the logic behind the MCP `evaluate` tool, in a class that examples can exercise.

- `AgentScriptEvaluator new evaluate: aString` compiles and runs the script and answers the printString of its last value as an `AgentResult`. A script whose last value is already an `AgentResult` (what every `AgentApi` selector answers) gets that result back as it is.
- `maxLength:` cuts a longer printString and says how many characters are missing. Whatever it is set to, no answer is longer than `AgentResult maxTextSize`.
- An `Error` in the script comes back as an error `AgentResult`.
"
Class {
	#name : 'AgentScriptEvaluator',
	#superclass : 'Object',
	#instVars : [
		'maxLength'
	],
	#category : 'VitifyCode-AgentApi',
	#package : 'VitifyCode-AgentApi'
}

{ #category : 'evaluating' }
AgentScriptEvaluator >> evaluate: aString [
	"Run the script and answer an AgentResult: its last value, or what went wrong"
	^ [ self resultFor: (self valueOf: aString) ]
		on: Error
		do: [ :error | error return: (AgentResult error: 'Error: ' , error class name , ' - ' , error messageText asString) ]
]

{ #category : 'initialization' }
AgentScriptEvaluator >> initialize [
	super initialize.
	maxLength := AgentResult maxTextSize
]

{ #category : 'accessing' }
AgentScriptEvaluator >> maxLength [
	"Characters of a printString kept in the answer"
	^ maxLength
]

{ #category : 'accessing' }
AgentScriptEvaluator >> maxLength: anInteger [
	"Cut a printString longer than anInteger characters"
	maxLength := anInteger
]

{ #category : 'private' }
AgentScriptEvaluator >> resultFor: anObject [
	"An AgentResult is the answer itself; anything else is answered as its printString, cut at maxLength"
	| printed |
	(anObject isKindOf: AgentResult) ifTrue: [ ^ anObject ].
	printed := anObject printString.
	^ AgentResult text: (printed size > maxLength
		ifTrue: [ (printed first: maxLength) , '... (truncated, ' , (printed size - maxLength) asString , ' more chars)' ]
		ifFalse: [ printed ])
]

{ #category : 'private' }
AgentScriptEvaluator >> valueOf: aString [
	"Compile aString as a script and answer its last value"
	^ Smalltalk compiler evaluate: aString
]

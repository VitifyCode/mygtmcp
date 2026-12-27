"
What every `AgentApi` call answers: text, whether it is an error, whether it was cut.
"
Class {
	#name : 'AgentResultExamples',
	#superclass : 'Object',
	#category : 'VitifyCode-AgentApi-Examples',
	#package : 'VitifyCode-AgentApi-Examples'
}

{ #category : 'examples' }
AgentResultExamples >> errorIsFlagged [
	<gtExample>
	| result |
	result := AgentResult error: 'ZeroDivide in PasHolding>>/'.
	self assert: result isError.
	self assert: result text equals: 'ZeroDivide in PasHolding>>/'.
	^ result
]

{ #category : 'examples' }
AgentResultExamples >> notImplementedNamesTheSelector [
	<gtExample>
	| result |
	result := AgentResult notImplemented: #sendersOf:limit:.
	self assert: result isError.
	self assert: (result text includesSubstring: 'not implemented').
	self assert: (result text includesSubstring: 'sendersOf:limit:').
	^ result
]

{ #category : 'examples' }
AgentResultExamples >> shortTextIsKeptWhole [
	<gtExample>
	| result |
	result := AgentResult text: 'three senders'.
	self assert: result text equals: 'three senders'.
	self assert: result truncated not.
	self assert: result isError not.
	^ result
]

{ #category : 'examples' }
AgentResultExamples >> sortedListIsDeterministic [
	"The same things in any order, strings or symbols, come back in one order"
	<gtExample>
	| lines |
	lines := AgentResult sortedLines: (Set withAll: #(#zeta 'alpha' #beta)).
	self assert: lines equals: #('alpha' 'beta' 'zeta').
	self assert: (AgentResult sortedLines: #('b' 'a' 'c')) equals: (AgentResult sortedLines: #('c' 'b' 'a')).
	^ lines
]

{ #category : 'examples' }
AgentResultExamples >> textIsCappedAtLimit [
	<gtExample>
	| result |
	result := AgentResult text: (String new: AgentResult maxTextSize + 500 withAll: $x).
	self assert: result text size <= AgentResult maxTextSize.
	^ result
]

{ #category : 'examples' }
AgentResultExamples >> truncatedFlagIsSet [
	"A cut text says so, in the flag and at its end, so the agent knows to ask for less"
	<gtExample>
	| result |
	result := self textIsCappedAtLimit.
	self assert: result truncated.
	self assert: (result text endsWith: AgentResult truncationMark).
	^ result
]

"
The seam for turning an exception or a failed example into a short text an agent can act on. Today it pins the shell only; the examples that describe a good summary come with the implementation.
"
Class {
	#name : 'AgentErrorSummaryExamples',
	#superclass : 'Object',
	#category : 'VitifyCode-AgentApi-Examples',
	#package : 'VitifyCode-AgentApi-Examples'
}

{ #category : 'examples' }
AgentErrorSummaryExamples >> fromExampleResultIsAShell [
	<gtExample>
	| results summary |
	results := AgentFixture withScratchExamplesDo: [ :aClass |
		aClass gtExamples collect: [ :each | each run ] ].
	summary := AgentErrorSummary fromExampleResult: (results detect: [ :each | each isFailure ]).
	self assert: summary class equals: AgentErrorSummary.
	self assert: (summary asAgentText includesSubstring: 'not implemented').
	^ summary
]

{ #category : 'examples' }
AgentErrorSummaryExamples >> fromExceptionIsAShell [
	<gtExample>
	| summary |
	summary := [ 1 / 0 ] on: ZeroDivide do: [ :error | AgentErrorSummary fromException: error ].
	self assert: summary class equals: AgentErrorSummary.
	self assert: summary asAgentText isString.
	self assert: (summary asAgentText includesSubstring: 'not implemented').
	^ summary
]

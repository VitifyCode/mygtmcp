"
What a good error summary is: built from a caught exception or a red example result, it says what failed, where in our code, and what to look at. Every error is raised on the fixture (`AgentFixture`).

Methods in the `fixtures` protocol build the errors; they are not examples.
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
AgentErrorSummaryExamples >> receiverPrintStringIsCapped [
	"A receiver with a long printString is cut to one short line, so it cannot flood the answer"
	<gtExample>
	| summary |
	summary := [ (1 to: 500) asOrderedCollection totalArea ]
		on: MessageNotUnderstood
		do: [ :error | AgentErrorSummary fromException: error ].
	self assert: summary receiverText size <= AgentErrorSummary receiverTextLimit.
	self assert: (summary receiverText beginsWith: 'an OrderedCollection(1 2 3').
	self assert: (summary receiverText endsWith: '...').
	self assert: summary receiverText lines size equals: 1.
	^ summary
]

{ #category : 'examples' }
AgentErrorSummaryExamples >> summaryHasErrorClassAndMessage [
	"Built from a caught exception, with no debugger and no UI: the class of the error, its message, its receiver"
	<gtExample>
	| summary |
	summary := self summaryOfNotAShape.
	self assert: summary class equals: AgentErrorSummary.
	self assert: summary errorClassName equals: 'MessageNotUnderstood'.
	self assert: (summary messageText includesSubstring: '#area').
	self assert: summary receiverText equals: '3'.
	^ summary
]

{ #category : 'fixtures' }
AgentErrorSummaryExamples >> summaryOfNotAShape [
	"A canvas holding 3, which is not a shape: totalArea sends it #area"
	^ [ AgentFixtureCanvas new add: 3; totalArea ]
		on: Error
		do: [ :error | AgentErrorSummary fromException: error ]
]

{ #category : 'examples' }
AgentErrorSummaryExamples >> zeroDivideHasClassAndReceiver [
	"An error without a message text still says its class and what it was sent to"
	<gtExample>
	| summary |
	summary := [ 1 / 0 ] on: ZeroDivide do: [ :error | AgentErrorSummary fromException: error ].
	self assert: summary errorClassName equals: 'ZeroDivide'.
	self assert: summary messageText equals: ''.
	self assert: summary receiverText equals: '1'.
	^ summary
]

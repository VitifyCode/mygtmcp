"
What an agent gets back when it sends a script to `AgentScriptEvaluator`, the logic behind the MCP `evaluate` tool: the script's last value as an `AgentResult`.

Every script here goes through `evaluate:with:`, which puts a time limit and a net around the call: an evaluator that lets a loop, a `Halt` or a `Warning` through must make its example fail, not stop the image that runs the examples.
"
Class {
	#name : 'AgentScriptEvaluatorExamples',
	#superclass : 'Object',
	#category : 'VitifyCode-AgentApi-Examples',
	#package : 'VitifyCode-AgentApi-Examples'
}

{ #category : 'examples' }
AgentScriptEvaluatorExamples >> blockingCallLimitIsDocumented [
	"What the timeout cannot stop is stated where an agent reads it: the class comment"
	<gtExample>
	| comment |
	comment := AgentScriptEvaluator comment.
	self assert: (comment includesSubstring: 'cannot be stopped').
	self assert: (comment includesSubstring: 'primitive').
	self assert: (comment includesSubstring: 'FFI').
	self assert: (comment includesSubstring: 'priority').
	self assert: AgentScriptEvaluator defaultTimeout > 0 seconds.
	self assert: AgentScriptEvaluator new timeout equals: AgentScriptEvaluator defaultTimeout.
	^ comment
]

{ #category : 'private' }
AgentScriptEvaluatorExamples >> evaluate: aString with: anEvaluator [
	"The evaluator's answer, or nil when the script got out of it: by looping past ten seconds, or by a Halt or a Warning nobody handled"
	^ [ [ anEvaluator evaluate: aString ]
		on: Halt , Warning
		do: [ :exception | exception return: nil ] ]
			valueWithin: 10 seconds
			onTimeout: [ nil ]
]

{ #category : 'examples' }
AgentScriptEvaluatorExamples >> evaluatesExpression [
	"The printString of the script's last value comes back as text, as the evaluate tool always did"
	<gtExample>
	| result |
	result := self evaluate: '3 + 4' with: AgentScriptEvaluator new.
	self assert: result class equals: AgentResult.
	self assert: result isError not.
	self assert: result text equals: '7'.
	self assert: (self evaluate: '| a | a := 3. a * 2. ''last''' with: AgentScriptEvaluator new) text equals: '''last'''.
	^ result
]

{ #category : 'examples' }
AgentScriptEvaluatorExamples >> infiniteLoopIsStopped [
	"A tight loop and a wait that nothing ends both come back once the evaluator's timeout has passed"
	<gtExample>
	| evaluator loop wait millis |
	evaluator := AgentScriptEvaluator new timeout: 300 milliSeconds.
	millis := Time millisecondsToRun: [
		loop := self evaluate: '[ true ] whileTrue. #never' with: evaluator.
		wait := self evaluate: 'Semaphore new wait. #never' with: evaluator ].
	self assert: loop class equals: AgentResult.
	self assert: wait class equals: AgentResult.
	self assert: (loop text includesSubstring: 'never') not.
	self assert: millis < 5000.
	^ loop
]

{ #category : 'examples' }
AgentScriptEvaluatorExamples >> nextScriptRunsAfterTimeout [
	"A stuck script does not block the next one, on the same evaluator or on a new one"
	<gtExample>
	| evaluator next |
	evaluator := AgentScriptEvaluator new timeout: 300 milliSeconds.
	self assert: (self evaluate: '[ true ] whileTrue' with: evaluator) isError.
	next := self evaluate: '3 + 4' with: evaluator.
	self assert: next isError not.
	self assert: next text equals: '7'.
	self assert: (self evaluate: '3 + 4' with: AgentScriptEvaluator new) text equals: '7'.
	^ next
]

{ #category : 'examples' }
AgentScriptEvaluatorExamples >> resultIsCapped [
	"A long printString is cut at maxLength and says how much is missing; nothing is ever longer than an AgentResult may be"
	<gtExample>
	| result huge |
	result := self evaluate: 'String new: 500 withAll: $x' with: (AgentScriptEvaluator new maxLength: 100).
	self assert: result isError not.
	self assert: (result text beginsWith: '''xxx').
	self assert: result text size < 200.
	self assert: (result text includesSubstring: 'truncated, 402 more chars').
	huge := self evaluate: 'String new: 20000 withAll: $x' with: (AgentScriptEvaluator new maxLength: 50000).
	self assert: huge text size <= AgentResult maxTextSize.
	self assert: huge truncated.
	^ result
]

{ #category : 'examples' }
AgentScriptEvaluatorExamples >> scriptCanUseAgentApi [
	"A script whose last value is an AgentResult gets that result back as it is, not its printString: what AgentApi answers is what the agent reads"
	<gtExample>
	| result direct |
	result := self evaluate: 'AgentApi new implementorsOf: #area' with: AgentScriptEvaluator new.
	direct := AgentApi new implementorsOf: #area.
	self assert: result class equals: AgentResult.
	self assert: result text equals: direct text.
	self assert: result isError equals: direct isError.
	^ result
]

{ #category : 'examples' }
AgentScriptEvaluatorExamples >> swallowedTimeoutIsSignalledAgain [
	"A loop that catches Exception around each step swallows the first timeout signal; the evaluator keeps signalling until the script is out. The loop here ends by itself after three seconds, so a broken evaluator fails the example instead of hanging the image"
	<gtExample>
	| result millis |
	millis := Time millisecondsToRun: [
		result := self
			evaluate: '| end | end := Time millisecondClockValue + 3000. [ Time millisecondClockValue < end ] whileTrue: [ [ 1 / 0 ] on: Exception do: [ :e | e return: 1 ] ]. #finished'
			with: (AgentScriptEvaluator new timeout: 200 milliSeconds) ].
	self assert: result class equals: AgentResult.
	self assert: result isError.
	self assert: (result text includesSubstring: 'Timeout').
	self assert: millis < 2500.
	^ result
]

{ #category : 'examples' }
AgentScriptEvaluatorExamples >> timeoutIsReportedAsError [
	"The answer is an error that says the script was stopped and after how long, so the agent sends a smaller script instead of waiting"
	<gtExample>
	| result |
	result := self evaluate: '[ true ] whileTrue' with: (AgentScriptEvaluator new timeout: 250 milliSeconds).
	self assert: result class equals: AgentResult.
	self assert: result isError.
	self assert: (result text includesSubstring: 'Timeout').
	self assert: (result text includesSubstring: '250 ms').
	self assert: (result text includesSubstring: 'stopped').
	^ result
]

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
AgentScriptEvaluatorExamples >> debuggersAndWindows [
	"How many debug sessions and windows the image holds. Garbage only makes it smaller, so one that opened shows as a larger number"
	^ DebugSession allInstances size + BlSpace allInstances size
]

{ #category : 'examples' }
AgentScriptEvaluatorExamples >> deprecationDoesNotStopTheScript [
	"Calling deprecated code is not a failure, also in an image set to raise a warning for it"
	<gtExample>
	| setting result |
	setting := Deprecation raiseWarning.
	result := [ Deprecation raiseWarning: true.
		self evaluate: 'self deprecated: ''the old way''. #afterDeprecation' with: (AgentScriptEvaluator new timeout: 2 seconds) ]
			ensure: [ Deprecation raiseWarning: setting ].
	self assert: result class equals: AgentResult.
	self assert: result isError not.
	self assert: result text equals: '#afterDeprecation'.
	^ result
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
AgentScriptEvaluatorExamples >> guideExampleScriptRuns [
	"The example script of the guide, the text between its first pair of code fences, is a script the evaluator answers without an error"
	<gtExample>
	| guide start script result |
	guide := AgentScriptEvaluator agentGuide.
	start := (guide findString: '```smalltalk') + '```smalltalk' size.
	script := guide copyFrom: start to: (guide findString: '```' startingAt: start) - 1.
	result := self evaluate: script with: (AgentScriptEvaluator new timeout: 5 seconds).
	self assert: result class equals: AgentResult.
	self assert: result isError not.
	self assert: (result text includesSubstring: 'area').
	^ result
]

{ #category : 'examples' }
AgentScriptEvaluatorExamples >> guideListsEverySelector [
	"The guide for agents has one line for each public selector of AgentApi and for no other, so a new selector cannot ship without its line"
	<gtExample>
	| guide selectors lines |
	guide := AgentScriptEvaluator agentGuide.
	selectors := AgentApi selectors reject: [ :each | each beginsWith: 'private' ].
	lines := guide lines select: [ :each | each beginsWith: '- `api ' ].
	selectors do: [ :each |
		self assert: (lines count: [ :line | line includesSubstring: '(`' , each , '`)' ]) equals: 1 ].
	self assert: lines size equals: selectors size.
	self assert: (guide includesSubstring: 'cannot be stopped').
	^ guide
]

{ #category : 'examples' }
AgentScriptEvaluatorExamples >> haltAnswersSummary [
	"A Halt, a Warning and an exception that is not an Error stop the script and come back as errors naming their class. A Notification that is only information does not stop it"
	<gtExample>
	| evaluator halt warning other |
	evaluator := AgentScriptEvaluator new.
	halt := self evaluate: 'self halt. #afterHalt' with: evaluator.
	self assert: halt class equals: AgentResult.
	self assert: halt isError.
	self assert: (halt text includesSubstring: 'Halt').
	self assert: (halt text includesSubstring: 'afterHalt') not.
	warning := self evaluate: 'Warning signal: ''careful''. #afterWarning' with: evaluator.
	self assert: warning class equals: AgentResult.
	self assert: warning isError.
	self assert: (warning text includesSubstring: 'Warning').
	self assert: (warning text includesSubstring: 'afterWarning') not.
	other := self evaluate: 'TestFailure new signal: ''odd''. #afterOther' with: evaluator.
	self assert: other class equals: AgentResult.
	self assert: other isError.
	self assert: (other text includesSubstring: 'TestFailure').
	self assert: (self evaluate: 'Notification signal: ''for your information''. #afterNotification' with: evaluator) text equals: '#afterNotification'.
	^ halt
]

{ #category : 'examples' }
AgentScriptEvaluatorExamples >> imageStillResponsiveAfterError [
	"After every kind of failing script the next script is answered, and other processes of the image still get their turn"
	<gtExample>
	| evaluator semaphore next |
	evaluator := AgentScriptEvaluator new.
	#('1 / 0' 'self halt' 'Warning signal: ''careful''' 'nil zork' '1 + ' 'zork bar') do: [ :each |
		| failed |
		failed := self evaluate: each with: evaluator.
		self assert: failed class equals: AgentResult.
		self assert: failed isError.
		self assert: (self evaluate: '3 + 4' with: evaluator) text equals: '7' ].
	semaphore := Semaphore new.
	[ semaphore signal ] fork.
	self assert: (semaphore waitTimeoutMilliseconds: 2000) not.
	next := self evaluate: '6 * 7' with: AgentScriptEvaluator new.
	self assert: next isError not.
	self assert: next text equals: '42'.
	^ next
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
AgentScriptEvaluatorExamples >> noDebuggerOpensOnError [
	"What opens a debugger when nobody handles it (an Error, a Halt, a Warning, a failed assertion) is answered as an error, quickly, and no debug session or window is left behind"
	<gtExample>
	| before evaluator results |
	before := self debuggersAndWindows.
	evaluator := AgentScriptEvaluator new timeout: 2 seconds.
	results := #('1 / 0' 'self halt' 'Halt now' 'Warning signal: ''careful''' 'nil zork' 'self assert: false' 'self error: ''boom''') collect: [ :each |
		| result millis |
		millis := Time millisecondsToRun: [ result := self evaluate: each with: evaluator ].
		self assert: result class equals: AgentResult.
		self assert: result isError.
		self assert: (result text includesSubstring: 'Timeout') not.
		self assert: millis < 1500.
		result ].
	self assert: self debuggersAndWindows <= before.
	^ results
]

{ #category : 'examples' }
AgentScriptEvaluatorExamples >> noDialogOnCompileError [
	"A script that does not compile, or names a variable or a class that does not exist, is answered as an error at once: nothing asks to correct it or to declare the name"
	<gtExample>
	| before evaluator results |
	before := self debuggersAndWindows.
	evaluator := AgentScriptEvaluator new timeout: 2 seconds.
	results := #('1 + ' 'zork bar' 'AgentFixtureThatIsNotThere new' '#(1 2' '| a | a := := 3' 'self foo: ]') collect: [ :each |
		| result millis |
		millis := Time millisecondsToRun: [ result := self evaluate: each with: evaluator ].
		self assert: result class equals: AgentResult.
		self assert: result isError.
		self assert: (result text includesSubstring: 'line 1').
		self assert: millis < 1500.
		result ].
	self assert: self debuggersAndWindows <= before.
	^ results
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
AgentScriptEvaluatorExamples >> runtimeErrorAnswersSummary [
	"An error while the script runs is answered as an error that names the exception class: AgentErrorSummary's text when it does, the evaluator's own line otherwise. The evaluate tool's old 'Error: Class - message' line is gone"
	<gtExample>
	| result notUnderstood |
	result := self evaluate: '1 / 0' with: AgentScriptEvaluator new.
	self assert: result class equals: AgentResult.
	self assert: result isError.
	self assert: (result text includesSubstring: 'ZeroDivide').
	self assert: (result text beginsWith: 'Error: ZeroDivide - ') not.
	notUnderstood := self evaluate: 'AgentFixtureCanvas sample zork' with: AgentScriptEvaluator new.
	self assert: notUnderstood isError.
	self assert: (notUnderstood text includesSubstring: 'MessageNotUnderstood').
	self assert: (notUnderstood text beginsWith: 'Error: ') not.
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
AgentScriptEvaluatorExamples >> syntaxErrorAnswersLineAndReason [
	"A script that does not compile is answered with the line, the compiler's reason and the line's text, so the agent can fix it without sending it again to find out"
	<gtExample>
	| result undeclared lf |
	lf := String lf.
	result := self evaluate: '| a |' , lf , 'a := 3.' , lf , 'a := 1 + .' , lf , 'a' with: AgentScriptEvaluator new.
	self assert: result class equals: AgentResult.
	self assert: result isError.
	self assert: (result text includesSubstring: 'line 3').
	self assert: (result text includesSubstring: 'Variable or expression expected').
	self assert: (result text includesSubstring: 'a := 1 + .').
	undeclared := self evaluate: '3 + 4.' , lf , 'zork bar' with: AgentScriptEvaluator new.
	self assert: undeclared isError.
	self assert: (undeclared text includesSubstring: 'line 2').
	self assert: (undeclared text includesSubstring: 'Undeclared variable').
	self assert: (undeclared text includesSubstring: 'zork bar').
	^ result
]

{ #category : 'examples' }
AgentScriptEvaluatorExamples >> undeclaredClassSaysHowToNameIt [
	"A script is compiled before it runs, so a class it defines itself is not known yet where it names it. The answer says how to name it; seen in the gate runs, where it cost a long script sent twice"
	<gtExample>
	| result guide |
	result := self evaluate: '3 + 4.' , String lf , 'NoSuchClassDefinedYet comment: 7' with: AgentScriptEvaluator new.
	guide := AgentScriptEvaluator agentGuide.
	self assert: result isError.
	self assert: (result text includesSubstring: 'Undeclared variable').
	self assert: (result text includesSubstring: '(Smalltalk at: #NoSuchClassDefinedYet)').
	self assert: (guide includesSubstring: '(Smalltalk at: #').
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

{ #category : 'examples' }
AgentScriptEvaluatorExamples >> uiRequestAnswersError [
	"A script that asks the user something has nobody to answer it: that is an error saying what was asked, not a nil the script goes on with. Telling the user something is not a question, and the script goes on"
	<gtExample>
	| evaluator request confirm |
	evaluator := AgentScriptEvaluator new timeout: 2 seconds.
	request := self evaluate: 'UIManager default request: ''name?''' with: evaluator.
	self assert: request class equals: AgentResult.
	self assert: request isError.
	self assert: (request text includesSubstring: 'user input').
	self assert: (request text includesSubstring: 'name?').
	confirm := self evaluate: '(self confirm: ''sure?'') ifTrue: [ #yes ] ifFalse: [ #no ]' with: evaluator.
	self assert: confirm class equals: AgentResult.
	self assert: confirm isError.
	self assert: (confirm text includesSubstring: 'sure?').
	self assert: (self evaluate: 'UIManager default inform: ''hello''. #afterInform' with: evaluator) text equals: '#afterInform'.
	^ request
]

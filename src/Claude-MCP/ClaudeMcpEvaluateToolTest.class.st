"
The `evaluate` tool over HTTP, as an MCP client sees it: the script's answer as plain text, errors flagged with `isError`, a stuck script stopped at the server's `evaluateTimeout`, and an answer to every call. The logic is `AgentScriptEvaluator`'s and has its own examples; these tests pin the wiring.

The loop in `testStuckScriptIsStoppedAndTheNextCallAnswers` ends by itself after three seconds, so a tool without a timeout fails the test instead of hanging the image.
"
Class {
	#name : 'ClaudeMcpEvaluateToolTest',
	#superclass : 'TestCase',
	#instVars : [
		'server',
		'client',
		'port'
	],
	#category : 'Claude-MCP',
	#package : 'Claude-MCP'
}

{ #category : 'private' }
ClaudeMcpEvaluateToolTest >> evaluate: aString [
	^ self evaluate: aString maxLength: 2000
]

{ #category : 'private' }
ClaudeMcpEvaluateToolTest >> evaluate: aString maxLength: anInteger [
	"The result of a tools/call of evaluate: a dictionary with 'content' and 'isError'"
	^ self post: 'tools/call' params: {
		'name' -> 'evaluate'.
		'arguments' -> { 'expression' -> aString. 'maxLength' -> anInteger } asDictionary } asDictionary
]

{ #category : 'private' }
ClaudeMcpEvaluateToolTest >> post: aMethodName params: aDictionary [
	client entity: (ZnEntity
		with: (STONJSON toString: {
			'jsonrpc' -> '2.0'.
			'id' -> 7.
			'method' -> aMethodName.
			'params' -> aDictionary } asDictionary)
		type: ZnMimeType applicationJson).
	client post.
	self assert: client response statusLine code equals: 200.
	^ (STONJSON fromString: client response contents) at: 'result'
]

{ #category : 'running' }
ClaudeMcpEvaluateToolTest >> setUp [
	super setUp.
	port := 3183.
	server := ClaudeMcpServer new.
	server port: port.
	"Synchronous, as in ClaudeGtLMcpServerTest: TestCase terminates the processes a test forks"
	server server beSynchronous.
	server start.
	client := ZnClient new
		timeout: 10;
		url: 'http://localhost:' , port printString , '/';
		yourself
]

{ #category : 'running' }
ClaudeMcpEvaluateToolTest >> tearDown [
	client ifNotNil: [ client close ].
	server ifNotNil: [ [ server stop ] on: Error do: [ :error | "never started" ] ].
	super tearDown
]

{ #category : 'private' }
ClaudeMcpEvaluateToolTest >> textOf: aResult [
	^ (aResult at: 'content') first at: 'text'
]

{ #category : 'tests' }
ClaudeMcpEvaluateToolTest >> testAScriptCanAnswerAnAgentResult [
	"What AgentApi answers reaches the client as its text, not as the printString of an AgentResult"
	| result |
	result := self evaluate: 'AgentResult text: ''three senders'''.
	self deny: (result at: 'isError').
	self assert: (self textOf: result) equals: 'three senders'.
	result := self evaluate: 'AgentResult error: ''no such class: Zork'''.
	self assert: (result at: 'isError').
	self assert: ((self textOf: result) includesSubstring: 'no such class: Zork')
]

{ #category : 'tests' }
ClaudeMcpEvaluateToolTest >> testErrorIsFlagged [
	"An error in the script is an isError result that names the exception, and still starts with 'Error: ' for callers that look for that"
	| result |
	result := self evaluate: '1 / 0'.
	self assert: (result at: 'isError').
	self assert: ((self textOf: result) includesSubstring: 'ZeroDivide').
	self assert: ((self textOf: result) beginsWith: 'Error: ').
	result := self evaluate: '3 + 4'.
	self deny: (result at: 'isError')
]

{ #category : 'tests' }
ClaudeMcpEvaluateToolTest >> testHaltAndWarningAreAnswered [
	"They used to get no answer at all: the server replied HTTP 400"
	| result |
	result := self evaluate: 'self halt. 3'.
	self assert: (result at: 'isError').
	self assert: ((self textOf: result) includesSubstring: 'Halt').
	result := self evaluate: 'Warning signal: ''careful''. 3'.
	self assert: (result at: 'isError').
	self assert: ((self textOf: result) includesSubstring: 'careful').
	self assert: (self textOf: (self evaluate: '3 + 4')) equals: '7'
]

{ #category : 'tests' }
ClaudeMcpEvaluateToolTest >> testMaxLengthStillCuts [
	| result |
	result := self evaluate: 'String new: 500 withAll: $x' maxLength: 100.
	self deny: (result at: 'isError').
	self assert: ((self textOf: result) beginsWith: '''xxx').
	self assert: ((self textOf: result) includesSubstring: 'truncated, 402 more chars')
]

{ #category : 'tests' }
ClaudeMcpEvaluateToolTest >> testStuckScriptIsStoppedAndTheNextCallAnswers [
	| result millis |
	server evaluateTimeout: 300 milliSeconds.
	millis := Time millisecondsToRun: [
		result := self evaluate: '| end | end := Time millisecondClockValue + 3000. [ Time millisecondClockValue < end ] whileTrue. #finished' ].
	self assert: (result at: 'isError').
	self assert: ((self textOf: result) includesSubstring: 'Timeout').
	self assert: millis < 2500.
	self assert: (self textOf: (self evaluate: '3 + 4')) equals: '7'
]

{ #category : 'tests' }
ClaudeMcpEvaluateToolTest >> testSyntaxErrorAnswersTheLine [
	| result |
	result := self evaluate: '3 + 4.' , String lf , '1 + '.
	self assert: (result at: 'isError').
	self assert: ((self textOf: result) includesSubstring: 'line 2').
	self assert: ((self textOf: result) includesSubstring: 'expected')
]

{ #category : 'tests' }
ClaudeMcpEvaluateToolTest >> testToolCallAnswersResultText [
	"A successful evaluation answers plain text, the printString of the last value, as it always did"
	| result direct |
	result := self evaluate: '3 + 4'.
	self deny: (result at: 'isError').
	self assert: (self textOf: result) equals: '7'.
	self assert: (self textOf: (self evaluate: '''loaded '' , 6 printString , '' packages''')) equals: '''loaded 6 packages'''.
	"What AgentApi answers is what the client reads, flagged when it is an error, as a selector that is still a shell answers"
	direct := AgentApi new implementorsOf: #area.
	result := self evaluate: 'AgentApi new implementorsOf: #area'.
	self assert: (result at: 'isError') equals: direct isError.
	self assert: ((self textOf: result) endsWith: direct text).
	direct isError ifFalse: [ self assert: (self textOf: result) equals: direct text ]
]

{ #category : 'tests' }
ClaudeMcpEvaluateToolTest >> testToolIsListed [
	"Same name and same two arguments as before, and a description that sends the agent to AgentApi"
	| tool |
	tool := ((self post: 'tools/list' params: Dictionary new) at: 'tools')
		detect: [ :each | (each at: 'name') = 'evaluate' ].
	self assert: (((tool at: 'inputSchema') at: 'properties') keys asArray sort: [ :a :b | a <= b ]) equals: #('expression' 'maxLength').
	self assert: ((tool at: 'description') includesSubstring: 'AgentApi').
	self assert: ((tool at: 'description') includesSubstring: 'isError')
]

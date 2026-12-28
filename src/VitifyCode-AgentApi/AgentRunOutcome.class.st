"
What happened when one gtExample ran, as a short text an agent can act on. `AgentApi >> runExample:in:` and `runExamplesIn:` answer with it.

`AgentRunOutcome of: aGtExample` runs the example. Then:
- `kind` is `'pass'`, `'fail'` (an assertion failed) or `'error'` (anything else was raised).
- `asAgentText` starts with the kind and `Class>>selector`. A pass adds what the example returned. A fail or an error adds the line in the example's own method, the reason, and that line's source on a second line.
- The reason of a failed `assert:equals:` is `expected X, actual Y`, read from the arguments of the assertion's frame on the stack of the failure, not from its message. Any other failure gives the failure's message; an error gives its description (the error class and its message).
- `asAgentResult` is an error answer unless the example passed.

A `Warning` (a deprecation, for instance) raised by the example is resumed, because nobody is there to answer it. An example that never ends is not stopped.

This class does not use `AgentErrorSummary`, which is a shell owned by other work.
"
Class {
	#name : 'AgentRunOutcome',
	#superclass : 'Object',
	#instVars : [
		'example',
		'kind',
		'value',
		'problem'
	],
	#category : 'VitifyCode-AgentApi',
	#package : 'VitifyCode-AgentApi'
}

{ #category : 'instance creation' }
AgentRunOutcome class >> of: aGtExampleOrTestCase [
	"Run a gtExample, or a TestCase instance, and answer what happened"
	^ ((aGtExampleOrTestCase isKindOf: TestCase) ifTrue: [ AgentTestOutcome ] ifFalse: [ AgentRunOutcome ]) new
		setExample: aGtExampleOrTestCase; run; yourself
]

{ #category : 'converting' }
AgentRunOutcome >> asAgentResult [
	"A pass is a text answer; a fail or an error is an error answer"
	^ self isPass
		ifTrue: [ AgentResult text: self asAgentText ]
		ifFalse: [ AgentResult error: self asAgentText ]
]

{ #category : 'converting' }
AgentRunOutcome >> asAgentText [
	"One line for a pass; for a fail or an error, one line with the line number and the reason, then the source of that line"
	^ String streamContents: [ :stream |
		stream nextPutAll: kind; space; nextPutAll: self name.
		self isPass
			ifTrue: [ self printValueOn: stream ]
			ifFalse: [
				| line |
				line := self line.
				line ifNotNil: [ stream nextPutAll: ' at line '; print: line ].
				stream nextPutAll: ': '; nextPutAll: self reason.
				line ifNotNil: [ stream lf; nextPutAll: '  '; nextPutAll: (self sourceOfLine: line) ] ] ]
]

{ #category : 'private' }
AgentRunOutcome >> assertEqualsContext [
	"The frame of the assert:equals: that failed, looked for between the signal and the example's own frame; nil when the failure is of another kind"
	| stop context |
	^ [ stop := self exampleContext.
		context := problem signalerContext.
		[ context isNil or: [ context == stop ] ] whileFalse: [
			context selector == #assert:equals: ifTrue: [ ^ context ].
			context := context sender ].
		nil ] on: Error do: [ :error | error return: nil ]
]

{ #category : 'private' }
AgentRunOutcome >> exampleContext [
	"The frame of the example's own method on the stack of the problem, or nil"
	^ [ problem signalerContext ifNotNil: [ :top |
			top findContextSuchThat: [ :each |
				each methodClass == example methodClass and: [ each selector == example selector ] ] ] ]
		on: Error do: [ :error | error return: nil ]
]

{ #category : 'testing' }
AgentRunOutcome >> isError [
	^ kind = 'error'
]

{ #category : 'testing' }
AgentRunOutcome >> isFail [
	^ kind = 'fail'
]

{ #category : 'testing' }
AgentRunOutcome >> isPass [
	^ kind = 'pass'
]

{ #category : 'testing' }
AgentRunOutcome >> isTest [
	"Whether what ran is an SUnit test and not a gtExample"
	^ example isKindOf: TestCase
]

{ #category : 'accessing' }
AgentRunOutcome >> kind [
	"'pass', 'fail' or 'error'"
	^ kind
]

{ #category : 'accessing' }
AgentRunOutcome >> line [
	"The line, from 1, of the example's method that was running when the problem was raised; nil when it cannot be told"
	^ [ self exampleContext ifNotNil: [ :context |
			(self source copyFrom: 1 to: context sourceNodeExecuted start) lines size ] ]
		on: Error do: [ :error | error return: nil ]
]

{ #category : 'accessing' }
AgentRunOutcome >> name [
	"Class>>selector of the example"
	^ example methodClass name, '>>', example selector
]

{ #category : 'private' }
AgentRunOutcome >> printValueOn: aStream [
	"What a pass answered, after the name"
	aStream nextPutAll: ' -> '; nextPutAll: (self shortPrintOf: value max: 60)
]

{ #category : 'accessing' }
AgentRunOutcome >> reason [
	"Why the example did not pass, on one line"
	(problem isKindOf: Exception) ifFalse: [ ^ 'no result' ].
	self isFail ifTrue: [
		self assertEqualsContext ifNotNil: [ :context |
			^ 'expected ', (self shortPrintOf: context arguments second max: 200),
				', actual ', (self shortPrintOf: context arguments first max: 200) ].
		^ self shortened: (problem messageText ifNil: [ problem description ]) max: 300 ].
	^ self shortened: problem description max: 300
]

{ #category : 'private' }
AgentRunOutcome >> run [
	| result |
	result := [ example run ] on: Warning do: [ :warning | warning resume: nil ].
	result isSuccess ifTrue: [ kind := 'pass'. value := result returnValue. ^ self ].
	kind := result isFailure ifTrue: [ 'fail' ] ifFalse: [ 'error' ].
	problem := result returnValue
]

{ #category : 'private' }
AgentRunOutcome >> setExample: aGtExample [
	example := aGtExample
]

{ #category : 'private' }
AgentRunOutcome >> shortPrintOf: anObject max: anInteger [
	^ self shortened: ([ anObject printString ] on: Error do: [ :error | error return: 'an object that cannot print itself' ]) max: anInteger
]

{ #category : 'private' }
AgentRunOutcome >> shortened: aString max: anInteger [
	"aString on one line and at most anInteger characters"
	| line |
	line := (aString asString lines collect: [ :each | each trimBoth ]) inject: '' into: [ :all :each |
		all isEmpty ifTrue: [ each ] ifFalse: [ all, ' ', each ] ].
	^ line size <= anInteger ifTrue: [ line ] ifFalse: [ (line first: anInteger - 3), '...' ]
]

{ #category : 'private' }
AgentRunOutcome >> source [
	^ (example methodClass >> example selector) sourceCode
]

{ #category : 'private' }
AgentRunOutcome >> sourceOfLine: anInteger [
	^ self shortened: (self source lines at: anInteger ifAbsent: [ '' ]) max: 200
]

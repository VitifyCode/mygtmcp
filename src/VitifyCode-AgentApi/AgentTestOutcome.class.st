"
What happened when one SUnit test ran: an `AgentRunOutcome` whose subject is a `TestCase` instance and not a gtExample.

The test runs with its setUp and tearDown. A failed assertion is a fail, any other error an error, a skipped test a pass. The line and the reason are worked out while the failure's stack is still there, inside the handler, and kept.
"
Class {
	#name : 'AgentTestOutcome',
	#superclass : 'AgentRunOutcome',
	#instVars : [
		'line',
		'reason'
	],
	#category : 'VitifyCode-AgentApi',
	#package : 'VitifyCode-AgentApi'
}

{ #category : 'private' }
AgentTestOutcome >> exampleContext [
	"The frame of the test's own method on the stack of the problem, or nil"
	^ [ problem signalerContext ifNotNil: [ :top |
			top findContextSuchThat: [ :each |
				each receiver == example and: [ each selector == example selector ] ] ] ]
		on: Error do: [ :error | error return: nil ]
]

{ #category : 'accessing' }
AgentTestOutcome >> line [
	^ line
]

{ #category : 'accessing' }
AgentTestOutcome >> name [
	"Class>>selector of the test"
	^ example class name, '>>', example selector
]

{ #category : 'private' }
AgentTestOutcome >> printValueOn: aStream [
	"A test answers nothing worth showing"
]

{ #category : 'accessing' }
AgentTestOutcome >> reason [
	^ reason ifNil: [ 'no result' ]
]

{ #category : 'private' }
AgentTestOutcome >> run [
	[ example runCaseManaged.
	kind := 'pass' ]
		on: TestSkipped, TestFailure, Error
		do: [ :exception |
			(exception isKindOf: TestSkipped)
				ifTrue: [ kind := 'pass' ]
				ifFalse: [
					kind := ((exception isKindOf: TestFailure) or: [ exception isKindOf: AssertionFailure ])
						ifTrue: [ 'fail' ]
						ifFalse: [ 'error' ].
					problem := exception.
					line := super line.
					reason := super reason ].
			exception return ]
]

{ #category : 'private' }
AgentTestOutcome >> source [
	^ (example class lookupSelector: example selector) sourceCode
]

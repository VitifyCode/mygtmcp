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

{ #category : 'fixtures' }
AgentErrorSummaryExamples >> * anObject [
	"Lets an example stand for the side of a square, so that a ZeroDivide is raised from inside AgentFixtureSquare>>area"
	^ 1 / 0
]

{ #category : 'examples' }
AgentErrorSummaryExamples >> countsRemovedFrames [
	"System frames are counted, not shown; so are the project frames beyond the five kept"
	<gtExample>
	| summary |
	summary := self summaryOfZeroDivideInFixture.
	"At least SmallInteger>>/, the three collection frames under totalArea, and BlockClosure>>on:do:"
	self assert: summary systemFrameCount >= 5.
	"At least the two frames of summaryOfZeroDivideInFixture and this example were left out"
	self assert: summary removedFrameCount >= (summary systemFrameCount + 2).
	^ summary
]

{ #category : 'examples' }
AgentErrorSummaryExamples >> fixtureFramesAreProjectFramesWithoutIceberg [
	"The definition of a project frame reads the method's package only, so it answers the same whether or not the repository is registered with Iceberg"
	<gtExample>
	| filter |
	filter := AgentErrorFrameFilter new.
	self assert: (filter isProjectMethod: AgentFixtureCanvas >> #totalArea).
	self assert: (filter isProjectMethod: AgentFixture class >> #sendersOf:).
	self assert: (filter isProjectMethod: self class >> #summaryOfNotAShape).
	"Pharo"
	self assert: (filter isProjectMethod: Collection >> #inject:into:) not.
	self assert: (filter isProjectMethod: SmallInteger >> #/) not.
	"GT: the frame every failed assertion of an example goes through"
	self assert: (filter isProjectMethod: Object >> #assert:equals:) not.
	self assert: (filter isProjectMethod: BaselineOfGToolkit >> #baseline:) not.
	^ filter
]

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
AgentErrorSummaryExamples >> keepsAtMostFiveFrames [
	"Seven project frames lead to this ZeroDivide: the five nearest to the error are kept"
	<gtExample>
	| summary |
	summary := self summaryOfZeroDivideInFixture.
	self assert: AgentErrorSummary maxFrames equals: 5.
	self assert: summary frames asArray equals: #(
		'AgentErrorSummaryExamples>>*'
		'AgentFixtureSquare>>area'
		'[] in AgentFixtureCanvas>>totalArea'
		'AgentFixtureCanvas>>totalArea'
		'[] in AgentErrorSummaryExamples>>summaryOfZeroDivideInFixture').
	^ summary
]

{ #category : 'examples' }
AgentErrorSummaryExamples >> keepsOnlyProjectFrames [
	"3 does not understand #area: the frames are ours, innermost first, without Object>>doesNotUnderstand: or the collection iterators"
	<gtExample>
	| summary |
	summary := self summaryOfNotAShape.
	self assert: summary frames asArray equals: #(
		'[] in AgentFixtureCanvas>>totalArea'
		'AgentFixtureCanvas>>totalArea'
		'[] in AgentErrorSummaryExamples>>summaryOfNotAShape'
		'AgentErrorSummaryExamples>>summaryOfNotAShape'
		'AgentErrorSummaryExamples>>keepsOnlyProjectFrames').
	self assert: (summary frames noneSatisfy: [ :each |
		(each includesSubstring: 'doesNotUnderstand') or: [ each includesSubstring: 'Collection' ] ]).
	self assert: summary systemFrameCount >= 4.
	^ summary
]

{ #category : 'examples' }
AgentErrorSummaryExamples >> otherErrorsHaveNoSelectorSuggestion [
	"Selector suggestions are for doesNotUnderstand: only"
	<gtExample>
	| summary |
	summary := self summaryOfZeroDivideInFixture.
	self assert: summary closeSelectors isEmpty.
	self assert: summary implementorsElsewhere isEmpty.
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
AgentErrorSummaryExamples >> saysWhereSelectorExistsElsewhere [
	"totalArea sent to a report, which has nothing like it: the summary names the class that implements it, ours first"
	<gtExample>
	| summary |
	summary := [ AgentFixtureReport new perform: #totalArea ]
		on: MessageNotUnderstood
		do: [ :error | AgentErrorSummary fromException: error ].
	self assert: summary implementorsElsewhere first equals: 'AgentFixtureCanvas'.
	self assert: summary implementorsElsewhere size <= 3.
	self assert: (summary closeSelectors includes: 'totalArea') not.
	^ summary
]

{ #category : 'examples' }
AgentErrorSummaryExamples >> suggestsCloseSelectorsOnReceiverClass [
	"totalAera for totalArea: the right selector is the first suggestion"
	<gtExample>
	| summary |
	summary := self summaryOfMisspeltSelector.
	self assert: summary errorClassName equals: 'MessageNotUnderstood'.
	self assert: summary closeSelectors first equals: 'totalArea'.
	self assert: summary closeSelectors size <= 3.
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
AgentErrorSummaryExamples >> summaryOfMisspeltSelector [
	"totalAera sent to a canvas, which understands totalArea. Sent with perform: so that this class loads without a warning about an unknown selector."
	^ [ AgentFixtureCanvas new perform: #totalAera ]
		on: MessageNotUnderstood
		do: [ :error | AgentErrorSummary fromException: error ]
]

{ #category : 'fixtures' }
AgentErrorSummaryExamples >> summaryOfNotAShape [
	"A canvas holding 3, which is not a shape: totalArea sends it #area"
	^ [ AgentFixtureCanvas new add: 3; totalArea ]
		on: Error
		do: [ :error | AgentErrorSummary fromException: error ]
]

{ #category : 'fixtures' }
AgentErrorSummaryExamples >> summaryOfZeroDivideInFixture [
	"A square whose side is this object: its area sends #* to it, which divides by zero"
	^ [ AgentFixtureCanvas new add: (AgentFixtureSquare side: self); totalArea ]
		on: ZeroDivide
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

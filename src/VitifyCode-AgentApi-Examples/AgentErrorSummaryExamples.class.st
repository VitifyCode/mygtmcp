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
AgentErrorSummaryExamples >> erroringExampleSaysWhatWasRaised [
	"An example that raises reads as one line: which example, which error"
	<gtExample>
	| summary |
	summary := AgentErrorSummary fromExampleResult: (self scratchResults detect: [ :each | each isError ]).
	self assert: summary causeLine equals: 'AgentFixtureScratchExamples>>erroringExample raised ZeroDivide'.
	self assert: summary errorClassName equals: 'ZeroDivide'.
	self assert: summary expected isNil.
	"Once the run is over the receiver can no longer be read from the stack: better none than a wrong one"
	self assert: summary receiverText equals: ''.
	self assert: summary frames asArray equals: #('AgentFixtureScratchExamples>>erroringExample').
	self assert: summary asAgentText lines size equals: 4.
	^ summary
]

{ #category : 'examples' }
AgentErrorSummaryExamples >> exampleResultKeepsTheExampleFrame [
	"The stack of a red example is still read after the run, from the error down to the example's own frame and no further: whatever ran the example is not part of the answer"
	<gtExample>
	| summary |
	summary := self summaryOfRedExample.
	self assert: summary frames first equals: 'AgentFixtureScratchExamples>>redExample'.
	self assert: summary frames size equals: 1.
	self assert: summary systemFrameCount >= 2.
	self assert: summary removedFrameCount equals: summary systemFrameCount.
	^ summary
]

{ #category : 'examples' }
AgentErrorSummaryExamples >> failedAssertionHasExpectedAndActual [
	"A red example reads as one line of cause: what was expected, what came"
	<gtExample>
	| summary |
	summary := self summaryOfRedExample.
	self assert: summary errorClassName equals: 'AssertionFailure'.
	self assert: summary expected equals: '3'.
	self assert: summary actual equals: '2'.
	self assert: summary causeLine equals: 'AgentFixtureScratchExamples>>redExample failed: expected 3, got 2'.
	self assert: summary causeLine lines size equals: 1.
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
AgentErrorSummaryExamples >> greenExampleIsNotAnError [
	"A green result has a cause line too, and nothing else"
	<gtExample>
	| summary |
	summary := AgentErrorSummary fromExampleResult: (self scratchResults detect: [ :each | each isSuccess ]).
	self assert: summary causeLine equals: 'AgentFixtureScratchExamples>>greenExample passed'.
	self assert: summary errorClassName equals: ''.
	self assert: summary frames isEmpty.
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
AgentErrorSummaryExamples >> namesTheExample [
	"The summary names the example as Class>>selector, also after its class was removed"
	<gtExample>
	| results names |
	results := self scratchResults.
	names := (results collect: [ :each | (AgentErrorSummary fromExampleResult: each) exampleName ]) asArray sort.
	self assert: names equals: #(
		'AgentFixtureScratchExamples>>erroringExample'
		'AgentFixtureScratchExamples>>greenExample'
		'AgentFixtureScratchExamples>>redExample').
	^ names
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
AgentErrorSummaryExamples >> sameErrorGivesSameText [
	"The same error twice reads the same, character for character: nothing of the moment (address, hash, time, process) is in the text"
	<gtExample>
	| first second |
	first := self summaryOfMisspeltSelector asAgentText.
	second := self summaryOfMisspeltSelector asAgentText.
	self assert: (first includesSubstring: 'totalAera').
	self assert: first equals: second.
	self assert: self summaryOfZeroDivideInFixture asAgentText equals: self summaryOfZeroDivideInFixture asAgentText.
	"The scratch class is created and removed twice: two different classes, one text"
	self assert: self summaryOfRedExample asAgentText equals: self summaryOfRedExample asAgentText.
	self assert: (self summaryOfRedExample asAgentText includesSubstring: 'Obsolete') not.
	^ first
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

{ #category : 'fixtures' }
AgentErrorSummaryExamples >> scratchResults [
	"The results of the fixture's three scratch examples: one green, one red, one erroring"
	^ AgentFixture withScratchExamplesDo: [ :aClass |
		aClass gtExamples collect: [ :each | each run ] ]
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
AgentErrorSummaryExamples >> summaryOfRedExample [
	^ AgentErrorSummary fromExampleResult: (self scratchResults detect: [ :each | each isFailure ])
]

{ #category : 'fixtures' }
AgentErrorSummaryExamples >> summaryOfZeroDivideInFixture [
	"A square whose side is this object: its area sends #* to it, which divides by zero"
	^ [ AgentFixtureCanvas new add: (AgentFixtureSquare side: self); totalArea ]
		on: ZeroDivide
		do: [ :error | AgentErrorSummary fromException: error ]
]

{ #category : 'examples' }
AgentErrorSummaryExamples >> textHasNoSystemFrames [
	"The text shows our frames and says how many others there were"
	<gtExample>
	| text |
	text := self summaryOfZeroDivideInFixture asAgentText.
	self assert: (text includesSubstring: 'AgentFixtureSquare>>area').
	self assert: (text includesSubstring: 'AgentFixtureCanvas>>totalArea').
	#('SmallInteger>>' 'inject:into:' 'OrderedCollection' 'on:do:' 'BlockClosure' 'GtExample') do: [ :each |
		self assert: (text includesSubstring: each) not ].
	self assert: (text includesSubstring: 'not shown').
	self assert: (text includesSubstring: 'system').
	^ text
]

{ #category : 'examples' }
AgentErrorSummaryExamples >> textIsUnderTwentyLines [
	"Whatever the error, twenty lines at most and no empty text"
	<gtExample>
	| texts |
	texts := {
		self summaryOfNotAShape.
		self summaryOfZeroDivideInFixture.
		self summaryOfMisspeltSelector.
		self summaryOfRedExample } , (self scratchResults collect: [ :each | AgentErrorSummary fromExampleResult: each ]) asArray
		collect: [ :each | each asAgentText ].
	texts do: [ :each |
		self assert: each isString.
		self assert: each notEmpty.
		self assert: (each includesSubstring: 'not implemented') not.
		self assert: each lines size <= 20.
		self assert: (each lines allSatisfy: [ :line | line size <= 250 ]) ].
	^ texts
]

{ #category : 'examples' }
AgentErrorSummaryExamples >> textLeadsWithTheErrorAndEndsWithTheSuggestion [
	"First the error class and message, then the receiver, the frames, and last what to look at"
	<gtExample>
	| lines |
	lines := self summaryOfMisspeltSelector asAgentText lines.
	self assert: lines first equals: 'MessageNotUnderstood: Message not understood: AgentFixtureCanvas >> #totalAera'.
	self assert: (lines at: 2) equals: 'receiver: an AgentFixtureCanvas'.
	self assert: (lines at: 3) equals: 'frames, innermost first:'.
	self assert: (lines at: 4) equals: '  [] in AgentErrorSummaryExamples>>summaryOfMisspeltSelector'.
	self assert: lines last equals: 'did you mean: totalArea'.
	^ lines
]

{ #category : 'examples' }
AgentErrorSummaryExamples >> textOfARedExampleLeadsWithTheCause [
	"For an example result the line of cause comes first, then the error as for an exception"
	<gtExample>
	| lines |
	lines := self summaryOfRedExample asAgentText lines.
	self assert: lines first equals: 'AgentFixtureScratchExamples>>redExample failed: expected 3, got 2'.
	self assert: (lines at: 2) equals: 'AssertionFailure: Assertion failed. Got 2 instead of 3.'.
	self assert: (lines at: 3) equals: 'frames, innermost first:'.
	self assert: (lines at: 4) equals: '  AgentFixtureScratchExamples>>redExample'.
	^ lines
]

{ #category : 'examples' }
AgentErrorSummaryExamples >> textOfAnErrorWithoutMessageLeadsWithItsClass [
	<gtExample>
	| lines |
	lines := self summaryOfZeroDivideInFixture asAgentText lines.
	self assert: lines first equals: 'ZeroDivide'.
	self assert: (lines at: 2) equals: 'receiver: 1'.
	^ lines
]

{ #category : 'examples' }
AgentErrorSummaryExamples >> textSaysWhereTheSelectorIsImplemented [
	<gtExample>
	| text |
	text := ([ AgentFixtureReport new perform: #totalArea ]
		on: MessageNotUnderstood
		do: [ :error | AgentErrorSummary fromException: error ]) asAgentText.
	self assert: (text includesSubstring: '#totalArea is implemented in: AgentFixtureCanvas').
	^ text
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

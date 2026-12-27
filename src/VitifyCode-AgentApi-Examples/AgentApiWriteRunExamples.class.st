"
The changing and running half of `AgentApi`: `compile:in:category:`, `runExample:in:`, `runExamplesIn:` and `diffSinceBaseline`.

Every example works on the scratch class of `AgentFixture withScratchExamplesDo:`, which is removed after the block, so nothing compiled here outlives its example and no red example is left where a test run could find it.
"
Class {
	#name : 'AgentApiWriteRunExamples',
	#superclass : 'Object',
	#category : 'VitifyCode-AgentApi-Examples',
	#package : 'VitifyCode-AgentApi-Examples'
}

{ #category : 'examples - diff' }
AgentApiWriteRunExamples >> addedClassIsOneLine [
	"A class that came after the baseline is one line with its number of methods, and no line once it is gone again"
	<gtExample>
	^ AgentChangeBaseline withFreshDo: [ :baseline |
		| inside after |
		inside := AgentFixture withScratchExamplesDo: [ :aClass | AgentApi new diffSinceBaseline ].
		after := AgentApi new diffSinceBaseline.
		self assert: inside text lines asArray equals: #(
			'1 change since baseline: 1 added, 0 changed, 0 removed'
			'added class AgentFixtureScratchExamples (3 methods)').
		self assert: after text equals: 'no changes since baseline'.
		inside ]
]

{ #category : 'examples - diff' }
AgentApiWriteRunExamples >> addedExampleAppearsInDiff [
	"A method the class did not have at the baseline is listed as added"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :aClass |
		AgentChangeBaseline withFreshDo: [ :baseline |
			| api result |
			api := AgentApi new.
			api compile: 'anotherExample
	<gtExample>
	^ 7' in: aClass name category: 'examples'.
			result := api diffSinceBaseline.
			self assert: result isError not.
			self assert: result text equals: '1 change since baseline: 1 added, 0 changed, 0 removed', String lf,
				'added AgentFixtureScratchExamples>>anotherExample'.
			result ] ]
]

{ #category : 'examples - run many' }
AgentApiWriteRunExamples >> allGreenRunIsOneLine [
	"When every example passes the answer is the counts alone, and not an error"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :aClass |
		| result |
		aClass removeSelector: #redExample.
		aClass removeSelector: #erroringExample.
		result := AgentApi new runExamplesIn: aClass name.
		self assert: result isError not.
		self assert: result text equals: '1 example in AgentFixtureScratchExamples: 1 green, 0 red, 0 error'.
		result ]
]

{ #category : 'examples - diff' }
AgentApiWriteRunExamples >> changedMethodAppearsInDiff [
	"A method compiled over an existing one with another source is listed as changed"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :aClass |
		AgentChangeBaseline withFreshDo: [ :baseline |
			| api result |
			api := AgentApi new.
			api compile: 'greenExample
	<gtExample>
	^ 7' in: aClass name category: 'examples'.
			result := api diffSinceBaseline.
			self assert: result isError not.
			self assert: result text equals: '1 change since baseline: 0 added, 1 changed, 0 removed', String lf,
				'changed AgentFixtureScratchExamples>>greenExample'.
			result ] ]
]

{ #category : 'examples - run many' }
AgentApiWriteRunExamples >> classRunCountsGreenRedError [
	"A class name runs the examples of that class"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :aClass |
		| result |
		result := AgentApi new runExamplesIn: aClass name.
		self assert: result isError.
		self assert: result text lines first equals: '3 examples in AgentFixtureScratchExamples: 1 green, 1 red, 1 error'.
		self assert: result text lines size equals: 5.
		result ]
]

{ #category : 'examples - compile' }
AgentApiWriteRunExamples >> compilesNewMethod [
	"A new method is installed in the class and the category asked for, and the answer names it"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :aClass |
		| result |
		result := AgentApi new compile: 'answer
	^ 42' in: aClass name category: 'accessing'.
		self assert: result class equals: AgentResult.
		self assert: result isError not.
		self assert: (aClass includesSelector: #answer).
		self assert: aClass new answer equals: 42.
		self assert: (aClass >> #answer) protocolName asString equals: 'accessing'.
		self assert: result text equals: 'compiled AgentFixtureScratchExamples>>answer (accessing)'.
		result ]
]

{ #category : 'examples - compile' }
AgentApiWriteRunExamples >> compilesOnTheClassSide [
	"'Name class' is the class side"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :aClass |
		| result |
		result := AgentApi new compile: 'answer
	^ 42' in: aClass name, ' class' category: 'accessing'.
		self assert: result isError not.
		self assert: aClass answer equals: 42.
		self assert: (aClass includesSelector: #answer) not.
		self assert: result text equals: 'compiled AgentFixtureScratchExamples class>>answer (accessing)'.
		result ]
]

{ #category : 'examples - compile' }
AgentApiWriteRunExamples >> emptyCategoryKeepsTheProtocol [
	"Replacing a method without naming a category leaves it where it was"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :aClass |
		| result |
		result := AgentApi new compile: 'greenExample
	^ 7' in: aClass name category: nil.
		self assert: result isError not.
		self assert: aClass new greenExample equals: 7.
		self assert: (aClass >> #greenExample) protocolName asString equals: 'examples'.
		self assert: result text equals: 'replaced AgentFixtureScratchExamples>>greenExample (examples)'.
		result ]
]

{ #category : 'examples - run one' }
AgentApiWriteRunExamples >> erroringExampleAnswersSummary [
	"An example that raises an error answers error, the example's name, the line and the error"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :aClass |
		| result |
		result := AgentApi new runExample: #erroringExample in: aClass name.
		self assert: result isError.
		self assert: (result text beginsWith: 'error AgentFixtureScratchExamples>>erroringExample').
		self assert: (result text includesSubstring: 'ZeroDivide').
		self assert: (result text includesSubstring: 'line 3').
		self assert: result text lines size <= 3.
		result ]
]

{ #category : 'examples - diff' }
AgentApiWriteRunExamples >> examplesDoNotMoveTheSharedBaseline [
	"The baseline an agent's run started from is the same object before and after an example took a fresh one"
	<gtExample>
	| shared |
	shared := AgentChangeBaseline current.
	AgentChangeBaseline withFreshDo: [ :baseline |
		self assert: baseline ~~ shared.
		self assert: AgentChangeBaseline current == baseline ].
	self assert: AgentChangeBaseline current == shared.
	^ shared
]

{ #category : 'examples - run one' }
AgentApiWriteRunExamples >> greenExampleAnswersPass [
	"A green example answers pass and its name, and is not an error"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :aClass |
		| result |
		result := AgentApi new runExample: #greenExample in: aClass name.
		self assert: result class equals: AgentResult.
		self assert: result isError not.
		self assert: (result text beginsWith: 'pass AgentFixtureScratchExamples>>greenExample').
		self assert: result text lines size equals: 1.
		result ]
]

{ #category : 'examples - diff' }
AgentApiWriteRunExamples >> noChangeAnswersEmptyDiff [
	"Right after a baseline nothing has changed, and the answer says so in one line"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :aClass |
		AgentChangeBaseline withFreshDo: [ :baseline |
			| result |
			result := AgentApi new diffSinceBaseline.
			self assert: result class equals: AgentResult.
			self assert: result isError not.
			self assert: result text equals: 'no changes since baseline'.
			result ] ]
]

{ #category : 'examples - run many' }
AgentApiWriteRunExamples >> packageRunCountsGreenRedError [
	"A package name runs the examples of its classes; the first line is the counts"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :aClass |
		| result |
		result := AgentApi new runExamplesIn: AgentFixture scratchPackageName.
		self assert: result class equals: AgentResult.
		self assert: result isError.
		self assert: result text lines first equals: '3 examples in VitifyCode-AgentApi-Scratch: 1 green, 1 red, 1 error'.
		result ]
]

{ #category : 'examples - run many' }
AgentApiWriteRunExamples >> packageRunListsOnlyFailures [
	"After the counts come the red and the erroring examples, sorted by name, each as runExample:in: answers it; the green ones are not listed"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :aClass |
		| api result lines |
		api := AgentApi new.
		result := api runExamplesIn: AgentFixture scratchPackageName.
		lines := result text lines.
		self assert: (result text includesSubstring: 'greenExample') not.
		self assert: lines size equals: 5.
		self assert: ((lines at: 2) beginsWith: 'error AgentFixtureScratchExamples>>erroringExample').
		self assert: ((lines at: 4) beginsWith: 'fail AgentFixtureScratchExamples>>redExample').
		self assert: (result text includesSubstring: (api runExample: #redExample in: aClass name) text).
		self assert: (result text includesSubstring: (api runExample: #erroringExample in: aClass name) text).
		result ]
]

{ #category : 'examples - run one' }
AgentApiWriteRunExamples >> redExampleAnswersExpectedAndActual [
	"A failed assertion answers fail, the line in the example, and what was expected and what came"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :aClass |
		| result |
		result := AgentApi new runExample: #redExample in: aClass name.
		self assert: result isError.
		self assert: (result text beginsWith: 'fail AgentFixtureScratchExamples>>redExample').
		self assert: (result text includesSubstring: 'expected 3').
		self assert: (result text includesSubstring: 'actual 2').
		self assert: (result text includesSubstring: 'line 3').
		self assert: result text lines size <= 3.
		result ]
]

{ #category : 'examples - diff' }
AgentApiWriteRunExamples >> removedClassIsOneLine [
	"A class of the baseline that is gone is one line with the number of methods it had"
	<gtExample>
	| baseline |
	baseline := AgentFixture withScratchExamplesDo: [ :aClass | AgentChangeBaseline new ].
	self assert: baseline changeLines equals: #('removed class AgentFixtureScratchExamples (3 methods)').
	^ baseline
]

{ #category : 'examples - diff' }
AgentApiWriteRunExamples >> removedMethodAppearsInDiff [
	"A method that is gone is listed as removed; with an added and a changed one the lines come sorted"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :aClass |
		AgentChangeBaseline withFreshDo: [ :baseline |
			| api result |
			api := AgentApi new.
			aClass removeSelector: #redExample.
			api compile: 'greenExample
	^ 7' in: aClass name category: 'examples'.
			api compile: 'answer
	^ 42' in: aClass name, ' class' category: 'accessing'.
			result := api diffSinceBaseline.
			self assert: result text lines asArray equals: #(
				'3 changes since baseline: 1 added, 1 changed, 1 removed'
				'added AgentFixtureScratchExamples class>>answer'
				'changed AgentFixtureScratchExamples>>greenExample'
				'removed AgentFixtureScratchExamples>>redExample').
			result ] ]
]

{ #category : 'examples - compile' }
AgentApiWriteRunExamples >> replacesExistingMethod [
	"Compiling a selector the class already has replaces the method, and the answer says so"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :aClass |
		| result |
		self assert: aClass selectors size equals: 3.
		result := AgentApi new compile: 'greenExample
	^ 7' in: aClass name category: 'examples'.
		self assert: result isError not.
		self assert: aClass selectors size equals: 3.
		self assert: aClass new greenExample equals: 7.
		self assert: result text equals: 'replaced AgentFixtureScratchExamples>>greenExample (examples)'.
		result ]
]

{ #category : 'examples - diff' }
AgentApiWriteRunExamples >> sameSourceIsNoChange [
	"Compiling a method again with the source it had is not a change"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :aClass |
		AgentChangeBaseline withFreshDo: [ :baseline |
			| api compiled result |
			api := AgentApi new.
			compiled := api compile: (aClass >> #greenExample) sourceCode in: aClass name category: 'examples'.
			self assert: (compiled text beginsWith: 'replaced').
			result := api diffSinceBaseline.
			self assert: result text equals: 'no changes since baseline'.
			result ] ]
]

{ #category : 'examples - compile' }
AgentApiWriteRunExamples >> syntaxErrorAnswersLineAndReason [
	"A syntax error is an answer with the line and the compiler's reason; nothing is installed and nothing opens"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :aClass |
		| result |
		result := AgentApi new compile: 'broken
	| a |
	a := 3 +.
	^ a' in: aClass name category: 'accessing'.
		self assert: result class equals: AgentResult.
		self assert: result isError.
		self assert: (result text includesSubstring: 'line 3').
		self assert: (result text includesSubstring: 'Variable or expression expected').
		self assert: (result text includesSubstring: 'AgentFixtureScratchExamples').
		self assert: result text lines size <= 3.
		self assert: (aClass includesSelector: #broken) not.
		result ]
]

{ #category : 'examples - run one' }
AgentApiWriteRunExamples >> threeCasesAnswerThreeDistinctResults [
	"Green, red and erroring read differently from their first word on"
	<gtExample>
	| words |
	words := AgentFixture withScratchExamplesDo: [ :aClass |
		#(#greenExample #redExample #erroringExample) collect: [ :each |
			(AgentApi new runExample: each in: aClass name) text substrings first ] ].
	self assert: words equals: #('pass' 'fail' 'error').
	^ words
]

{ #category : 'examples - compile' }
AgentApiWriteRunExamples >> undeclaredVariableIsAnError [
	"A name the compiler does not know is refused with its line, instead of being compiled as an undeclared variable"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :aClass |
		| result |
		result := AgentApi new compile: 'broken
	^ zork + 1' in: aClass name category: 'accessing'.
		self assert: result isError.
		self assert: (result text includesSubstring: 'zork').
		self assert: (result text includesSubstring: 'line 2').
		self assert: (aClass includesSelector: #broken) not.
		result ]
]

{ #category : 'examples - compile' }
AgentApiWriteRunExamples >> unknownClassIsAnError [
	"A class that does not exist is an answer, not an exception"
	<gtExample>
	| result |
	result := AgentApi new compile: 'answer
	^ 42' in: #AgentFixtureNoSuchClass category: 'accessing'.
	self assert: result class equals: AgentResult.
	self assert: result isError.
	self assert: result text equals: 'unknown class: AgentFixtureNoSuchClass'.
	^ result
]

{ #category : 'examples - run many' }
AgentApiWriteRunExamples >> unknownClassOrPackageIsAnError [
	"A name that is neither a class nor a package is an answer"
	<gtExample>
	| result |
	result := AgentApi new runExamplesIn: 'AgentFixtureNoSuchThing'.
	self assert: result isError.
	self assert: result text equals: 'unknown class or package: AgentFixtureNoSuchThing'.
	^ result
]

{ #category : 'examples - run one' }
AgentApiWriteRunExamples >> unknownExampleIsAnError [
	"A class or a selector that does not exist, or a method that is not an example, is an answer"
	<gtExample>
	| api result |
	api := AgentApi new.
	result := api runExample: #sampleCanvasAddsUp in: #AgentFixtureNoSuchClass.
	self assert: result isError.
	self assert: result text equals: 'unknown class: AgentFixtureNoSuchClass'.
	result := api runExample: #noSuchExample in: #AgentFixtureCanvas.
	self assert: result isError.
	self assert: result text equals: 'unknown example: AgentFixtureCanvas>>noSuchExample'.
	result := api runExample: #totalArea in: #AgentFixtureCanvas.
	self assert: result isError.
	self assert: result text equals: 'not an example: AgentFixtureCanvas>>totalArea'.
	^ result
]

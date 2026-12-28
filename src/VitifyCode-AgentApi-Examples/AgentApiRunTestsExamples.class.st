"
`AgentApi>>runExample:in:` and `runExamplesIn:` on SUnit tests, and `runExamplesIn:` on more than one class or package.

The projects' tests are mostly `TestCase` subclasses, which have no gtExamples: an agent that can only run examples has to write its own test runner. Every example here works on the scratch classes of `AgentFixture`, removed after the block.
"
Class {
	#name : 'AgentApiRunTestsExamples',
	#superclass : 'Object',
	#category : 'VitifyCode-AgentApi-Examples',
	#package : 'VitifyCode-AgentApi-Examples'
}

{ #category : 'examples' }
AgentApiRunTestsExamples >> greenTestAnswersPass [
	"One test is run with its setUp, and a pass is one line"
	<gtExample>
	^ AgentFixture withScratchTestsDo: [ :aClass |
		| result |
		result := AgentApi new runExample: #testGreen in: aClass name.
		self assert: result isError not.
		self assert: result text equals: 'pass AgentFixtureScratchTest>>testGreen'.
		result ]
]

{ #category : 'examples' }
AgentApiRunTestsExamples >> packagePatternRunsEveryMatch [
	"A name with a star runs the packages it matches; one that matches none is an error"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :examples |
		AgentFixture withScratchTestsDo: [ :tests |
			| api result none |
			api := AgentApi new.
			result := api runExamplesIn: 'VitifyCode-AgentApi-Scr*'.
			none := api runExamplesIn: 'NoSuchPackageAnywhere*'.
			self assert: result isError.
			self assert: result text lines first equals: '6 examples and tests in VitifyCode-AgentApi-Scr*: 2 green, 2 red, 2 error'.
			self assert: none isError.
			self assert: none text equals: 'no package matches: NoSuchPackageAnywhere*'.
			result ] ]
]

{ #category : 'examples' }
AgentApiRunTestsExamples >> packageRunMixesExamplesAndTests [
	"A package is run whole: the gtExamples and the tests of its classes, counted together"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :examples |
		AgentFixture withScratchTestsDo: [ :tests |
			| result |
			result := AgentApi new runExamplesIn: examples package name.
			self assert: result isError.
			self assert: result text lines first equals: '6 examples and tests in ', examples package name, ': 2 green, 2 red, 2 error'.
			self assert: (result text includesSubstring: 'fail AgentFixtureScratchExamples>>redExample').
			self assert: (result text includesSubstring: 'fail AgentFixtureScratchTest>>testRed').
			result ] ]
]

{ #category : 'examples' }
AgentApiRunTestsExamples >> redTestAnswersExpectedAndActual [
	"A failed assert:equals: of a test answers the line, what was expected and what came, then the source of the line"
	<gtExample>
	^ AgentFixture withScratchTestsDo: [ :aClass |
		| result |
		result := AgentApi new runExample: #testRed in: aClass name.
		self assert: result isError.
		self assert: result text lines asArray equals: #(
			'fail AgentFixtureScratchTest>>testRed at line 2: expected 3, actual 2'
			'  self assert: value equals: 3').
		result ]
]

{ #category : 'examples' }
AgentApiRunTestsExamples >> severalNamesRunTogether [
	"Names separated by spaces are run in one go and counted together; one unknown name is an error and nothing runs"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :examples |
		AgentFixture withScratchTestsDo: [ :tests |
			| api result unknown |
			api := AgentApi new.
			result := api runExamplesIn: examples name, ' ', tests name.
			unknown := api runExamplesIn: examples name, ' NoSuchClassAnywhere'.
			self assert: result text lines first equals: '6 examples and tests in AgentFixtureScratchExamples AgentFixtureScratchTest: 2 green, 2 red, 2 error'.
			self assert: unknown isError.
			self assert: unknown text equals: 'unknown class or package: NoSuchClassAnywhere'.
			result ] ]
]

{ #category : 'examples' }
AgentApiRunTestsExamples >> slowRunSaysWhereTheTimeWent [
	"A run that takes longer than the report's threshold ends with how long it took and the classes that took longest, so the agent can ask for less next time. Seen in the gate: a pattern that also matched a slow package cost 39 s, twice, and nothing said why. A quick run has no such line"
	<gtExample>
	^ AgentFixture withScratchExamplesDo: [ :examples |
		AgentFixture withScratchTestsDo: [ :tests |
			| runnables slow quick last |
			runnables := examples gtExamples asArray, tests buildSuite tests asArray.
			slow := (AgentRunReport new slowThreshold: 0 seconds; setTitle: 'both'; run: runnables; yourself) asAgentText.
			quick := (AgentRunReport of: runnables titled: 'both') asAgentText.
			last := slow lines last.
			self assert: (last beginsWith: 'took ').
			self assert: (last includesSubstring: ' s; slowest: ').
			self assert: (last includesSubstring: 'AgentFixtureScratchTest ').
			self assert: (last includesSubstring: 'AgentFixtureScratchExamples ').
			self assert: (quick includesSubstring: 'slowest') not.
			self assert: slow lines allButLast equals: quick lines.
			slow ] ]
]

{ #category : 'examples' }
AgentApiRunTestsExamples >> testClassRunCountsGreenRedError [
	"A TestCase subclass is run test by test: the counts first, then only the red and erroring ones with their cause"
	<gtExample>
	^ AgentFixture withScratchTestsDo: [ :aClass |
		| result lines |
		result := AgentApi new runExamplesIn: aClass name.
		lines := result text lines.
		self assert: result isError.
		self assert: lines first equals: '3 tests in AgentFixtureScratchTest: 1 green, 1 red, 1 error'.
		self assert: (lines second beginsWith: 'error AgentFixtureScratchTest>>testErroring at line 2: ZeroDivide').
		self assert: (lines includes: 'fail AgentFixtureScratchTest>>testRed at line 2: expected 3, actual 2').
		self assert: (result text includesSubstring: 'testGreen') not.
		result ]
]

{ #category : 'examples' }
AgentApiRunTestsExamples >> unknownTestIsAnError [
	"A selector that is not a test of the class is an error answer"
	<gtExample>
	^ AgentFixture withScratchTestsDo: [ :aClass |
		| result |
		result := AgentApi new runExample: #testNothingAtAll in: aClass name.
		self assert: result isError.
		self assert: result text equals: 'unknown example: AgentFixtureScratchTest>>testNothingAtAll'.
		result ]
]

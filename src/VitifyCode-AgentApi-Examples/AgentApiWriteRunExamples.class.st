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

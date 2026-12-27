"
One example per `AgentApi` selector. Today each pins the shell: the selector exists, takes these arguments and answers an `AgentResult` saying it is not implemented.

Whoever implements a selector replaces its example here with real ones first, sees them fail, then writes the code.
"
Class {
	#name : 'AgentApiExamples',
	#superclass : 'Object',
	#category : 'VitifyCode-AgentApi-Examples',
	#package : 'VitifyCode-AgentApi-Examples'
}

{ #category : 'asserting' }
AgentApiExamples >> assertShell: aResult selector: aSelector [
	self assert: aResult class equals: AgentResult.
	self assert: aResult isError.
	self assert: (aResult text includesSubstring: 'not implemented').
	self assert: (aResult text includesSubstring: aSelector).
	^ aResult
]

{ #category : 'examples' }
AgentApiExamples >> apiHasTenSelectors [
	"The public protocol is these ten and no more; a new one is a contract change"
	<gtExample>
	| selectors |
	selectors := (AgentApi selectors reject: [ :each | each beginsWith: 'private' ]) asSortedCollection asArray.
	self assert: selectors equals: #(#classSummaryOf: #compile:in:category: #contextFor:depth: #diffSinceBaseline #examplesFor: #implementorsOf: #referencesTo: #runExample:in: #runExamplesIn: #sendersOf:limit:).
	^ selectors
]

{ #category : 'examples' }
AgentApiExamples >> classSummaryOfIsAShell [
	<gtExample>
	^ self assertShell: (AgentApi new classSummaryOf: #AgentFixtureCanvas) selector: #classSummaryOf:
]

{ #category : 'examples' }
AgentApiExamples >> compileInCategoryIsAShell [
	<gtExample>
	^ self assertShell: (AgentApi new compile: 'answer ^ 42' in: #AgentFixtureCanvas category: 'accessing') selector: #compile:in:category:
]

{ #category : 'examples' }
AgentApiExamples >> contextForDepthIsAShell [
	<gtExample>
	^ self assertShell: (AgentApi new contextFor: #AgentFixtureCanvas depth: 1) selector: #contextFor:depth:
]

{ #category : 'examples' }
AgentApiExamples >> diffSinceBaselineIsAShell [
	<gtExample>
	^ self assertShell: (AgentApi new diffSinceBaseline) selector: #diffSinceBaseline
]

{ #category : 'examples' }
AgentApiExamples >> examplesForIsAShell [
	<gtExample>
	^ self assertShell: (AgentApi new examplesFor: #AgentFixtureCanvas) selector: #examplesFor:
]

{ #category : 'examples' }
AgentApiExamples >> implementorsOfIsAShell [
	<gtExample>
	^ self assertShell: (AgentApi new implementorsOf: #area) selector: #implementorsOf:
]

{ #category : 'examples' }
AgentApiExamples >> referencesToIsAShell [
	<gtExample>
	^ self assertShell: (AgentApi new referencesTo: #AgentFixtureCircle) selector: #referencesTo:
]

{ #category : 'examples' }
AgentApiExamples >> runExampleInIsAShell [
	<gtExample>
	^ self assertShell: (AgentApi new runExample: #sampleCanvasAddsUp in: #AgentFixtureExamples) selector: #runExample:in:
]

{ #category : 'examples' }
AgentApiExamples >> runExamplesInIsAShell [
	<gtExample>
	^ self assertShell: (AgentApi new runExamplesIn: #AgentFixtureExamples) selector: #runExamplesIn:
]

{ #category : 'examples' }
AgentApiExamples >> sendersOfLimitIsAShell [
	<gtExample>
	^ self assertShell: (AgentApi new sendersOf: #area limit: 10) selector: #sendersOf:limit:
]

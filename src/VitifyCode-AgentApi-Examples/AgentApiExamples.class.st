"
Pins the public protocol of `AgentApi`: twelve selectors and no more. Adding one, or changing what one takes, is a contract change and starts here, in a commit of its own.

What each selector answers is pinned by `AgentApiLookupExamples` (the six lookups) and `AgentApiWriteRunExamples` (compile, run, diff).
"
Class {
	#name : 'AgentApiExamples',
	#superclass : 'Object',
	#category : 'VitifyCode-AgentApi-Examples',
	#package : 'VitifyCode-AgentApi-Examples'
}

{ #category : 'examples' }
AgentApiExamples >> apiHasTwelveSelectors [
	"The public protocol is these twelve and no more; a new one is a contract change"
	<gtExample>
	| selectors |
	selectors := (AgentApi selectors reject: [ :each | each beginsWith: 'private' ]) asSortedCollection asArray.
	self assert: selectors equals: #(#classSummaryOf: #compile:in:category: #contextFor:depth: #defineClass:superclass:instanceVariables:package: #diffSinceBaseline #examplesFor: #implementorsOf: #referencesTo: #runExample:in: #runExamplesIn: #sendersOf:limit: #tool:with:).
	^ selectors
]

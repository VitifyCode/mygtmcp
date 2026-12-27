"
The one object an agent's script talks to: ten selectors, each answering an `AgentResult`.

Looking up: `sendersOf:limit:`, `implementorsOf:`, `referencesTo:`, `examplesFor:`, `classSummaryOf:`, `contextFor:depth:`.
Changing and running: `compile:in:category:`, `runExample:in:`, `runExamplesIn:`, `diffSinceBaseline`.

This is the contract shell: every selector answers `AgentResult notImplemented:`. The protocol is fixed. To add a selector or change what one takes, change `AgentApiExamples>>apiHasTenSelectors` first, on its own.

Class and selector arguments are symbols or strings. Helper methods that are not part of the protocol start with `private`.
"
Class {
	#name : 'AgentApi',
	#superclass : 'Object',
	#category : 'VitifyCode-AgentApi',
	#package : 'VitifyCode-AgentApi'
}

{ #category : 'looking up' }
AgentApi >> classSummaryOf: aClassName [
	"One compact block for the class: superclass, package, comment, variables, subclasses, and the methods of each side with their line counts. A class too big for one answer lists method names only and says so. An unknown class answers the close class names."
	^ AgentLookup new classSummaryResultOf: aClassName
]

{ #category : 'changing and running' }
AgentApi >> compile: aSourceString in: aClassName category: aCategoryName [
	^ AgentResult notImplemented: #compile:in:category:
]

{ #category : 'looking up' }
AgentApi >> contextFor: aClassName depth: anInteger [
	"The context pack of the class in one answer: its summary and source, who refers to it, who sends its selectors, its examples and its collaborators. Depth 1 names the collaborators, depth 2 adds their summaries, depth 3 those of their collaborators. A pack too big for one answer is shortened, far collaborators and method source first, and ends with what was cut (AgentLookupPack)."
	^ AgentLookup new contextResultFor: aClassName depth: anInteger
]

{ #category : 'changing and running' }
AgentApi >> diffSinceBaseline [
	^ AgentResult notImplemented: #diffSinceBaseline
]

{ #category : 'looking up' }
AgentApi >> examplesFor: aClassName [
	"The gtExamples that refer to the class, one Class>>selector line each under a header with the count, project packages first. A class without any says so."
	^ AgentLookup new examplesResultOf: aClassName
]

{ #category : 'looking up' }
AgentApi >> implementorsOf: aSelector [
	"The methods named aSelector, one Class>>selector line per implementing class under a header with the count, project packages first"
	^ AgentLookup new implementorsResultOf: aSelector
]

{ #category : 'looking up' }
AgentApi >> referencesTo: aClassName [
	"The methods that refer to the class, one Class>>selector line each under a header with the count, project packages first. An unknown class answers the close class names."
	^ AgentLookup new referencesResultOf: aClassName
]

{ #category : 'changing and running' }
AgentApi >> runExample: aSelector in: aClassName [
	^ AgentResult notImplemented: #runExample:in:
]

{ #category : 'changing and running' }
AgentApi >> runExamplesIn: aClassName [
	^ AgentResult notImplemented: #runExamplesIn:
]

{ #category : 'looking up' }
AgentApi >> sendersOf: aSelector limit: anInteger [
	"The methods that send aSelector, one Class>>selector line each under a header with the count, at most anInteger of them.
	Project packages come first, then the rest, each group sorted. A project package is one outside the GT and Pharo distribution: GT's baseline does not load it, none of its methods has its source in the Pharo sources file, and it is not a baseline (AgentLookup>>isProjectPackage:). Iceberg is not asked, so it holds whether or not the repository is registered with it."
	^ AgentLookup new sendersResultOf: aSelector limit: anInteger
]

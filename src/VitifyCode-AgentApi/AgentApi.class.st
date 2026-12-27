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
	^ AgentResult notImplemented: #classSummaryOf:
]

{ #category : 'changing and running' }
AgentApi >> compile: aSourceString in: aClassName category: aCategoryName [
	^ AgentResult notImplemented: #compile:in:category:
]

{ #category : 'looking up' }
AgentApi >> contextFor: aClassName depth: anInteger [
	^ AgentResult notImplemented: #contextFor:depth:
]

{ #category : 'changing and running' }
AgentApi >> diffSinceBaseline [
	^ AgentResult notImplemented: #diffSinceBaseline
]

{ #category : 'looking up' }
AgentApi >> examplesFor: aClassName [
	^ AgentResult notImplemented: #examplesFor:
]

{ #category : 'looking up' }
AgentApi >> implementorsOf: aSelector [
	^ AgentResult notImplemented: #implementorsOf:
]

{ #category : 'looking up' }
AgentApi >> referencesTo: aClassName [
	^ AgentResult notImplemented: #referencesTo:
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
	^ AgentResult notImplemented: #sendersOf:limit:
]

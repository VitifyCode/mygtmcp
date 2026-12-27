"
The six lookups of `AgentApi`: senders, implementors, references, examples, a class summary and the context pack that composes them.

They assert on the facts stated in `AgentFixture`'s class comment. `area` is a common selector in a full image, so the examples check that the fixture's methods are in the answer and where they stand, never that they are the whole answer.

The methods in the `asserting` protocol read an answer back: its first line is a header, the lines after it are `Class>>selector`.
"
Class {
	#name : 'AgentApiLookupExamples',
	#superclass : 'Object',
	#category : 'VitifyCode-AgentApi-Examples',
	#package : 'VitifyCode-AgentApi-Examples'
}

{ #category : 'asserting' }
AgentApiLookupExamples >> assertProjectLinesFirst: lines [
	"Every line of a project package stands before every other line, and each of the two groups is sorted"
	| flags project others |
	flags := lines collect: [ :each | self isProjectLine: each ].
	project := (1 to: lines size) select: [ :index | flags at: index ] thenCollect: [ :index | lines at: index ].
	others := (1 to: lines size) reject: [ :index | flags at: index ] thenCollect: [ :index | lines at: index ].
	self assert: lines asArray equals: project asArray , others asArray.
	self assert: project asArray equals: (AgentResult sortedLines: project).
	self assert: others asArray equals: (AgentResult sortedLines: others).
	^ lines
]

{ #category : 'examples - examples' }
AgentApiLookupExamples >> classWithoutExamplesSaysSo [
	"A class no gtExample refers to answers a count of zero and says why, and it is not an error"
	<gtExample>
	| result |
	result := AgentFixture withScratchExamplesDo: [ :aClass | AgentApi new examplesFor: aClass name ].
	self assert: result isError not.
	self
		assert: result text
		equals: 'examples for ' , AgentFixture scratchClassName , ': 0 (no gtExample refers to it)'.
	self assert: ((AgentApi new examplesFor: #AgentFixtureCanvsa) text beginsWith: 'no class named AgentFixtureCanvsa. Close names: AgentFixtureCanvas').
	^ result
]

{ #category : 'examples - examples' }
AgentApiLookupExamples >> examplesCoveringFixtureClass [
	"The gtExamples that refer to AgentFixtureCanvas are listed, and nothing that is not a gtExample"
	<gtExample>
	| result lines |
	result := AgentApi new examplesFor: #AgentFixtureCanvas.
	self assert: result isError not.
	lines := self methodLinesOf: result.
	self assert: result text lines first equals: 'examples for AgentFixtureCanvas: ' , lines size printString.
	self assert: (lines includes: 'AgentFixtureExamples>>sampleCanvasAddsUp').
	lines do: [ :each |
		self assert: ((self methodAt: each) hasPragmaNamed: #gtExample).
		self assert: ((self methodAt: each) referencedClasses includes: AgentFixtureCanvas) ].
	self assertProjectLinesFirst: lines.
	^ result
]

{ #category : 'examples - implementors' }
AgentApiLookupExamples >> implementorsOfPolymorphicSelector [
	"Every class of the fixture that implements area is listed, before any implementor from GT or Pharo"
	<gtExample>
	| result lines |
	result := AgentApi new implementorsOf: #area.
	self assert: result isError not.
	lines := self methodLinesOf: result.
	self assert: result text lines first equals: 'implementors of #area: ' , lines size printString.
	AgentFixture knownImplementorsOfArea do: [ :each |
		self assert: (lines includes: each , '>>area') ].
	self assert: (lines first: 3) asArray equals: #('AgentFixtureCircle>>area' 'AgentFixtureShape>>area' 'AgentFixtureSquare>>area').
	self assert: lines size > 3.
	self assertProjectLinesFirst: lines.
	self assert: (AgentApi new implementorsOf: 'area') text equals: result text.
	^ result
]

{ #category : 'examples - implementors' }
AgentApiLookupExamples >> implementorsOfUnknownSelector [
	"A selector nobody implements answers a count of zero and no lines, not an error"
	<gtExample>
	| result |
	result := AgentApi new implementorsOf: #zorkNobodyImplementsThis.
	self assert: result isError not.
	self assert: result text equals: 'implementors of #zorkNobodyImplementsThis: 0'.
	self assert: (AgentApi new implementorsOf: 'zork nobody: even interned this') isError not.
	^ result
]

{ #category : 'asserting' }
AgentApiLookupExamples >> isProjectLine: aLine [
	"Whether the method a Class>>selector line names is in a project package"
	^ AgentLookup new isProjectPackage: (self methodAt: aLine) package
]

{ #category : 'asserting' }
AgentApiLookupExamples >> methodAt: aLine [
	"The method a Class>>selector line names"
	| index className selector class |
	index := aLine indexOfSubCollection: '>>'.
	className := aLine first: index - 1.
	selector := (aLine allButFirst: index + 1) asSymbol.
	class := (className endsWith: ' class')
		ifTrue: [ (Smalltalk globals at: (className allButLast: 6) asSymbol) class ]
		ifFalse: [ Smalltalk globals at: className asSymbol ].
	^ class >> selector
]

{ #category : 'asserting' }
AgentApiLookupExamples >> methodLinesOf: aResult [
	"The lines after the header"
	^ aResult text lines allButFirst
]

{ #category : 'examples - senders' }
AgentApiLookupExamples >> projectPackagesAreThoseOutsideTheDistribution [
	"What 'project packages first' means: the fixture is one; Pharo's kernel, a GT package and a baseline are not"
	<gtExample>
	| lookup |
	lookup := AgentLookup new.
	self assert: (lookup isProjectPackage: AgentFixture package).
	self assert: (lookup isProjectPackage: AgentApi package).
	self assert: (lookup isProjectPackage: Object package) not.
	self assert: (lookup isProjectPackage: GtExample package) not.
	self assert: (lookup isProjectPackage: BaselineOfMyGtMcp package) not.
	^ lookup
]

{ #category : 'examples - references' }
AgentApiLookupExamples >> referencesToFixtureClass [
	"AgentFixtureCanvas class>>sample refers to AgentFixtureCircle, and no other method of the fixture does"
	<gtExample>
	| result lines |
	result := AgentApi new referencesTo: #AgentFixtureCircle.
	self assert: result isError not.
	lines := self methodLinesOf: result.
	self assert: result text lines first equals: 'references to AgentFixtureCircle: ' , lines size printString.
	self assert: (lines includes: 'AgentFixtureCanvas class>>sample').
	self
		assert: (lines select: [ :each | (self methodAt: each) package == AgentFixture package ]) asArray
		equals: #('AgentFixtureCanvas class>>sample').
	self assertProjectLinesFirst: lines.
	self assert: (AgentApi new referencesTo: 'AgentFixtureCircle') text equals: result text.
	self assert: ((self methodLinesOf: (AgentApi new referencesTo: #AgentFixtureSquare)) includes: 'AgentFixtureCanvas class>>sample').
	^ result
]

{ #category : 'examples - references' }
AgentApiLookupExamples >> referencesToUnknownClassSuggestsNames [
	"A misspelt class name answers the close class names, and it is not an error"
	<gtExample>
	| result |
	result := AgentApi new referencesTo: #AgentFixtureCircel.
	self assert: result isError not.
	self assert: (result text beginsWith: 'no class named AgentFixtureCircel. Close names: AgentFixtureCircle').
	self assert: result text lines size equals: 1.
	self assert: (AgentApi new referencesTo: 'Qqzzxxyy') text equals: 'no class named Qqzzxxyy'.
	self assert: (AgentApi new referencesTo: 'Qqzzxxyy') isError not.
	^ result
]

{ #category : 'examples - senders' }
AgentApiLookupExamples >> sendersAcceptAString [
	"A selector given as a string answers what the symbol answers"
	<gtExample>
	| result |
	result := AgentApi new sendersOf: 'area' limit: 5.
	self assert: result isError not.
	self assert: result text equals: (AgentApi new sendersOf: #area limit: 5) text.
	^ result
]

{ #category : 'examples - senders' }
AgentApiLookupExamples >> sendersLimitMustBePositive [
	"A limit that is not a positive integer is an error that says so, not an exception"
	<gtExample>
	| result |
	result := AgentApi new sendersOf: #area limit: 0.
	self assert: result isError.
	self assert: (result text includesSubstring: 'limit').
	self assert: (AgentApi new sendersOf: #area limit: nil) isError.
	^ result
]

{ #category : 'examples - senders' }
AgentApiLookupExamples >> sendersOfKnownSelector [
	"The three senders the fixture states are in the answer as Class>>selector lines, before any sender from GT or Pharo"
	<gtExample>
	| result lines |
	result := AgentApi new sendersOf: #area limit: 1000.
	self assert: result isError not.
	self assert: (result text lines first beginsWith: 'senders of #area: ').
	lines := self methodLinesOf: result.
	AgentFixture knownSendersOfArea do: [ :each |
		self assert: (lines includes: each).
		self assert: (self isProjectLine: each) ].
	self assert: lines size > 3.
	self assert: (lines anySatisfy: [ :each | (self isProjectLine: each) not ]).
	self assertProjectLinesFirst: lines.
	^ result
]

{ #category : 'examples - senders' }
AgentApiLookupExamples >> sendersOfUnknownSelectorIsEmptyNotError [
	"A selector nobody sends answers a count of zero and no lines"
	<gtExample>
	| result |
	result := AgentApi new sendersOf: #zorkNobodySendsThis limit: 10.
	self assert: result isError not.
	self assert: result text equals: 'senders of #zorkNobodySendsThis: 0'.
	self assert: (AgentApi new sendersOf: 'zork nobody: even interned this' limit: 10) isError not.
	^ result
]

{ #category : 'examples - senders' }
AgentApiLookupExamples >> sendersRespectLimit [
	"A limit of two answers the first two lines of the whole answer, and the header says how many there are"
	<gtExample>
	| result lines all |
	result := AgentApi new sendersOf: #area limit: 2.
	self assert: result isError not.
	lines := self methodLinesOf: result.
	self assert: lines size equals: 2.
	all := self methodLinesOf: (AgentApi new sendersOf: #area limit: 1000).
	self assert: lines asArray equals: (all first: 2) asArray.
	self assert: result text lines first equals: 'senders of #area: ' , all size printString , ', showing the first 2 (project packages first)'.
	self assert: result truncated not.
	^ result
]

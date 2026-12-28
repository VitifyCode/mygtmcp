"
The entry point of the fixture: a tiny domain with known facts, for examples of code lookups and example runs to assert on. Nothing else should depend on it.

The facts:
- Six classes: `AgentFixture`, `AgentFixtureShape`, `AgentFixtureCircle`, `AgentFixtureSquare`, `AgentFixtureCanvas`, `AgentFixtureReport`.
- `area` is the polymorphic selector, with three implementors: `AgentFixtureShape`, `AgentFixtureCircle`, `AgentFixtureSquare`.
- `area` has three senders: `AgentFixtureShape>>describe`, `AgentFixtureCanvas>>totalArea`, `AgentFixtureCanvas>>largest`.
- Three scratch examples, one green, one red, one erroring. They exist only inside `withScratchExamplesDo:`, in a class and a package created for the block and removed after it, so a test run never finds a red example here.

The class side computes the facts from the code (`sendersOf:`, `implementorsOf:`) and also states them (`knownSendersOfArea`, `knownImplementorsOfArea`); `AgentFixtureExamples` keeps the two in step.
"
Class {
	#name : 'AgentFixture',
	#superclass : 'Object',
	#category : 'VitifyCode-AgentApi-Fixtures',
	#package : 'VitifyCode-AgentApi-Fixtures'
}

{ #category : 'facts' }
AgentFixture class >> classNames [
	^ (self package definedClasses collect: [ :each | each name ]) asSortedCollection asArray
]

{ #category : 'facts' }
AgentFixture class >> implementorsOf: aSelector [
	"Class names of the fixture that implement aSelector, sorted"
	^ ((self package definedClasses select: [ :each | each includesSelector: aSelector ])
		collect: [ :each | each name asString ]) asSortedCollection asArray
]

{ #category : 'facts' }
AgentFixture class >> knownImplementorsOfArea [
	^ #('AgentFixtureCircle' 'AgentFixtureShape' 'AgentFixtureSquare')
]

{ #category : 'facts' }
AgentFixture class >> knownSendersOfArea [
	^ #('AgentFixtureCanvas>>largest' 'AgentFixtureCanvas>>totalArea' 'AgentFixtureShape>>describe')
]

{ #category : 'scratch examples' }
AgentFixture class >> scratchClassName [
	^ #AgentFixtureScratchExamples
]

{ #category : 'scratch examples' }
AgentFixture class >> scratchPackageName [
	^ 'VitifyCode-AgentApi-Scratch'
]

{ #category : 'facts' }
AgentFixture class >> sendersOf: aSelector [
	"Methods of the fixture that send aSelector, as 'Class>>selector', sorted"
	^ ((self package definedClasses flatCollect: [ :each | each methods ])
		select: [ :each | each sendsSelector: aSelector ]
		thenCollect: [ :each | each methodClass name, '>>', each selector ]) asSortedCollection asArray
]

{ #category : 'scratch examples' }
AgentFixture class >> scratchTestClassName [
	^ #AgentFixtureScratchTest
]

{ #category : 'scratch examples' }
AgentFixture class >> withScratchExamplesDo: aBlock [
	"Evaluate aBlock with a class holding one green, one red and one erroring gtExample.
	The class and its package are removed afterwards, whatever happens."
	| scratch |
	scratch := (Object << self scratchClassName package: self scratchPackageName) install.
	^ [ scratch compile: 'greenExample
	<gtExample>
	^ AgentFixtureCanvas sample' classified: 'examples'.
		scratch compile: 'redExample
	<gtExample>
	self assert: AgentFixtureCanvas sample shapes size equals: 3.
	^ AgentFixtureCanvas sample' classified: 'examples'.
		scratch compile: 'erroringExample
	<gtExample>
	^ AgentFixtureCanvas sample shapes size / 0' classified: 'examples'.
		aBlock value: scratch ]
		ensure: [
			scratch removeFromSystem.
			(PackageOrganizer default packageNamed: self scratchPackageName ifAbsent: [ nil ])
				ifNotNil: [ :package | package removeFromSystem ] ]
]

{ #category : 'scratch examples' }
AgentFixture class >> withScratchTestsDo: aBlock [
	"Evaluate aBlock with a TestCase subclass holding one green, one red and one erroring test; the green one needs its setUp.
	The class is removed afterwards, whatever happens, and its package too when nothing else is in it."
	| scratch |
	scratch := (TestCase << self scratchTestClassName slots: { #value }; package: self scratchPackageName) install.
	^ [ scratch compile: 'setUp
	super setUp.
	value := 2' classified: 'running'.
		scratch compile: 'testGreen
	self assert: value equals: 2' classified: 'tests'.
		scratch compile: 'testRed
	self assert: value equals: 3' classified: 'tests'.
		scratch compile: 'testErroring
	^ value / 0' classified: 'tests'.
		aBlock value: scratch ]
		ensure: [
			scratch removeFromSystem.
			(PackageOrganizer default packageNamed: self scratchPackageName ifAbsent: [ nil ])
				ifNotNil: [ :package | package definedClasses isEmpty ifTrue: [ package removeFromSystem ] ] ]
]

"
Pins the facts of the fixture in `VitifyCode-AgentApi-Fixtures`: the other examples assert on them, so they must not drift.
"
Class {
	#name : 'AgentFixtureExamples',
	#superclass : 'Object',
	#category : 'VitifyCode-AgentApi-Examples',
	#package : 'VitifyCode-AgentApi-Examples'
}

{ #category : 'examples' }
AgentFixtureExamples >> fixtureHasKnownImplementors [
	"#area is the polymorphic selector of the fixture"
	<gtExample>
	| implementors |
	implementors := AgentFixture implementorsOf: #area.
	self assert: implementors equals: AgentFixture knownImplementorsOfArea.
	self assert: implementors size equals: 3.
	^ implementors
]

{ #category : 'examples' }
AgentFixtureExamples >> fixtureHasKnownSenders [
	"The senders the fixture declares are the senders the code has"
	<gtExample>
	| senders |
	senders := AgentFixture sendersOf: #area.
	self assert: senders equals: AgentFixture knownSendersOfArea.
	self assert: senders size equals: 3.
	^ senders
]

{ #category : 'examples' }
AgentFixtureExamples >> fixtureHasOneErroringExample [
	<gtExample>
	| results |
	results := AgentFixture withScratchExamplesDo: [ :aClass |
		aClass gtExamples collect: [ :each | each run ] ].
	self assert: (results count: [ :each | each isError ]) equals: 1.
	^ results
]

{ #category : 'examples' }
AgentFixtureExamples >> fixtureHasOneGreenExample [
	<gtExample>
	| results |
	results := AgentFixture withScratchExamplesDo: [ :aClass |
		aClass gtExamples collect: [ :each | each run ] ].
	self assert: results size equals: 3.
	self assert: (results count: [ :each | each isSuccess ]) equals: 1.
	^ results
]

{ #category : 'examples' }
AgentFixtureExamples >> fixtureHasOneRedExample [
	<gtExample>
	| results |
	results := AgentFixture withScratchExamplesDo: [ :aClass |
		aClass gtExamples collect: [ :each | each run ] ].
	self assert: (results count: [ :each | each isFailure ]) equals: 1.
	^ results
]

{ #category : 'examples' }
AgentFixtureExamples >> fixtureHasSixClasses [
	<gtExample>
	| names |
	names := AgentFixture classNames.
	self assert: names size equals: 6.
	self assert: (names includes: #AgentFixtureCanvas).
	^ names
]

{ #category : 'examples' }
AgentFixtureExamples >> sampleCanvasAddsUp [
	"The fixture works as a small domain: a circle of radius 1 and a square of side 2"
	<gtExample>
	| canvas |
	canvas := AgentFixtureCanvas sample.
	self assert: canvas shapes size equals: 2.
	self assert: (canvas totalArea closeTo: Float pi + 4).
	self assert: canvas largest name equals: 'square'.
	^ canvas
]

{ #category : 'examples' }
AgentFixtureExamples >> scratchExamplesLeaveNothingBehind [
	"The red and the erroring example exist only while the block runs, so no test run ever finds them"
	<gtExample>
	| name |
	name := AgentFixture withScratchExamplesDo: [ :aClass | aClass name ].
	self assert: (Smalltalk globals includesKey: name) not.
	self assert: (PackageOrganizer default packageNames includes: AgentFixture scratchPackageName) not.
	^ name
]

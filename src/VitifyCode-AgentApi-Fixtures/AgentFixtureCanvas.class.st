"
Holds shapes. `totalArea` and `largest` are two of the three senders of `area`.

`AgentFixtureCanvas class >> sample` is the only method that refers to `AgentFixtureCircle` and `AgentFixtureSquare`.
"
Class {
	#name : 'AgentFixtureCanvas',
	#superclass : 'Object',
	#instVars : [
		'shapes'
	],
	#category : 'VitifyCode-AgentApi-Fixtures',
	#package : 'VitifyCode-AgentApi-Fixtures'
}

{ #category : 'instance creation' }
AgentFixtureCanvas class >> sample [
	"A circle of radius 1 and a square of side 2"
	^ self new
		add: (AgentFixtureCircle radius: 1);
		add: (AgentFixtureSquare side: 2);
		yourself
]

{ #category : 'adding' }
AgentFixtureCanvas >> add: aShape [
	shapes add: aShape.
	^ aShape
]

{ #category : 'initialization' }
AgentFixtureCanvas >> initialize [
	super initialize.
	shapes := OrderedCollection new
]

{ #category : 'accessing' }
AgentFixtureCanvas >> largest [
	^ shapes detectMax: [ :each | each area ]
]

{ #category : 'accessing' }
AgentFixtureCanvas >> shapes [
	^ shapes
]

{ #category : 'accessing' }
AgentFixtureCanvas >> totalArea [
	^ shapes inject: 0 into: [ :sum :each | sum + each area ]
]

"
A square. One of the three implementors of `area`.
"
Class {
	#name : 'AgentFixtureSquare',
	#superclass : 'AgentFixtureShape',
	#instVars : [
		'side'
	],
	#category : 'VitifyCode-AgentApi-Fixtures',
	#package : 'VitifyCode-AgentApi-Fixtures'
}

{ #category : 'instance creation' }
AgentFixtureSquare class >> side: aNumber [
	^ self new side: aNumber
]

{ #category : 'accessing' }
AgentFixtureSquare >> area [
	^ side * side
]

{ #category : 'accessing' }
AgentFixtureSquare >> name [
	^ 'square'
]

{ #category : 'accessing' }
AgentFixtureSquare >> side: aNumber [
	side := aNumber
]

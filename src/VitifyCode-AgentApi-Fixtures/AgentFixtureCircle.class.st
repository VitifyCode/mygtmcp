"
A circle. One of the three implementors of `area`.
"
Class {
	#name : 'AgentFixtureCircle',
	#superclass : 'AgentFixtureShape',
	#instVars : [
		'radius'
	],
	#category : 'VitifyCode-AgentApi-Fixtures',
	#package : 'VitifyCode-AgentApi-Fixtures'
}

{ #category : 'instance creation' }
AgentFixtureCircle class >> radius: aNumber [
	^ self new radius: aNumber
]

{ #category : 'accessing' }
AgentFixtureCircle >> area [
	^ Float pi * radius * radius
]

{ #category : 'accessing' }
AgentFixtureCircle >> name [
	^ 'circle'
]

{ #category : 'accessing' }
AgentFixtureCircle >> radius: aNumber [
	radius := aNumber
]

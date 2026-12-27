"
The abstract shape of the fixture domain. Subclasses answer `area` and `name`.

`describe` is one of the three senders of `area` (see `AgentFixture`).
"
Class {
	#name : 'AgentFixtureShape',
	#superclass : 'Object',
	#category : 'VitifyCode-AgentApi-Fixtures',
	#package : 'VitifyCode-AgentApi-Fixtures'
}

{ #category : 'accessing' }
AgentFixtureShape >> area [
	^ self subclassResponsibility
]

{ #category : 'printing' }
AgentFixtureShape >> describe [
	^ self name, ' of area ', (self area printShowingDecimalPlaces: 2)
]

{ #category : 'accessing' }
AgentFixtureShape >> name [
	^ self subclassResponsibility
]

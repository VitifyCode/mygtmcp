"
Prints a canvas. It reaches shapes only through `AgentFixtureCanvas` and `describe`, so it is not a sender of `area`.
"
Class {
	#name : 'AgentFixtureReport',
	#superclass : 'Object',
	#category : 'VitifyCode-AgentApi-Fixtures',
	#package : 'VitifyCode-AgentApi-Fixtures'
}

{ #category : 'printing' }
AgentFixtureReport >> summaryOf: aCanvas [
	^ String streamContents: [ :stream |
		aCanvas shapes
			do: [ :each | stream nextPutAll: each describe ]
			separatedBy: [ stream nextPutAll: ', ' ] ]
]

Class {
	#name : 'BaselineOfMyGtMcp',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfMyGtMcp',
	#package : 'BaselineOfMyGtMcp'
}

{ #category : 'loading' }
BaselineOfMyGtMcp class >> loadLepiter [
	IceRepository registry  
		detect: [ :aRepository |
			aRepository name = 'mygtmcp' ]
		ifFound: [ :aRepository | 
			| defaultDatabase currentProperties |
			defaultDatabase := LeDatabasesRegistry defaultLogicalDatabase.
			currentProperties := defaultDatabase properties.
			currentProperties addRegisteredDirectory: aRepository repositoryDirectory / 'lepiter'.
			defaultDatabase reload ]
		ifNone: [
			self inform: 'Repository not found.' ]
]

{ #category : 'baseline' }
BaselineOfMyGtMcp >> baseline: spec [
	<baseline>
		^ spec for: #common do: [
			spec package: 'MyGtMcp'.
			spec
				package: 'Claude-MCP'
				with: [ spec requires: #('VitifyCode-AgentApi') ].
			spec package: 'VitifyCode-AgentApi'.
			spec package: 'VitifyCode-AgentApi-Fixtures'.
			spec
				package: 'VitifyCode-AgentApi-Examples'
				with: [ spec requires: #('VitifyCode-AgentApi' 'VitifyCode-AgentApi-Fixtures') ]
		]
]

"
The server executes whatever it is sent, so who can reach its port is the only protection. These tests pin that it listens on this machine only unless asked otherwise.
"
Class {
	#name : 'ClaudeMcpServerBindingTest',
	#superclass : 'TestCase',
	#instVars : [
		'server',
		'port'
	],
	#category : 'Claude-MCP',
	#package : 'Claude-MCP'
}

{ #category : 'private' }
ClaudeMcpServerBindingTest >> canConnectTo: anAddress [
	| socket |
	socket := Socket newTCP.
	^ [ [ socket connectTo: anAddress port: port waitForConnectionFor: 2.
		socket isConnected ]
			on: Error
			do: [ :error | false ] ]
		ensure: [ socket closeAndDestroy ]
]

{ #category : 'private' }
ClaudeMcpServerBindingTest >> otherAddressOfThisMachine [
	"An address of this machine that is not the loopback one, or nil when it has none"
	| address |
	address := [ NetNameResolver localHostAddress ] on: Error do: [ :error | nil ].
	^ (address isNil or: [ address = NetNameResolver loopBackAddress or: [ address first = 127 ] ])
		ifTrue: [ nil ]
		ifFalse: [ address ]
]

{ #category : 'running' }
ClaudeMcpServerBindingTest >> setUp [
	super setUp.
	port := 3178.
	server := ClaudeMcpServer new.
	server port: port.
	server server beSynchronous
]

{ #category : 'running' }
ClaudeMcpServerBindingTest >> tearDown [
	server ifNotNil: [ [ server stop ] on: Error do: [ :error | "never started" ] ].
	super tearDown
]

{ #category : 'tests' }
ClaudeMcpServerBindingTest >> testAllInterfacesIsOptIn [
	server listenOnAllInterfaces.
	server start.
	self deny: server listensOnLoopbackOnly.
	self assert: server server server bindingAddress isNil.
	self assert: (self canConnectTo: NetNameResolver loopBackAddress).
	self otherAddressOfThisMachine ifNotNil: [ :address |
		self assert: (self canConnectTo: address) ]
]

{ #category : 'tests' }
ClaudeMcpServerBindingTest >> testChoiceSurvivesRestart [
	server start.
	server stop.
	server start.
	self assert: server server server bindingAddress equals: NetNameResolver loopBackAddress.
	server stop.
	server listenOnAllInterfaces.
	server start.
	server stop.
	server start.
	self assert: server server server bindingAddress isNil
]

{ #category : 'tests' }
ClaudeMcpServerBindingTest >> testListensOnLoopbackByDefault [
	server start.
	self assert: server listensOnLoopbackOnly.
	self assert: server server server bindingAddress equals: NetNameResolver loopBackAddress.
	self assert: (self canConnectTo: NetNameResolver loopBackAddress)
]

{ #category : 'tests' }
ClaudeMcpServerBindingTest >> testLoopbackOnlyCanBeChosenAgain [
	server listenOnAllInterfaces.
	server listenOnLoopbackOnly.
	server start.
	self assert: server listensOnLoopbackOnly.
	self assert: server server server bindingAddress equals: NetNameResolver loopBackAddress
]

{ #category : 'tests' }
ClaudeMcpServerBindingTest >> testRefusesTheMachinesOtherAddress [
	"Skipped on a machine with no address but the loopback one"
	| address |
	address := self otherAddressOfThisMachine.
	address ifNil: [ ^ self skip ].
	server start.
	self deny: (self canConnectTo: address)
]

{ #category : 'tests' }
ClaudeMcpServerBindingTest >> testStillAnswersToolCalls [
	"Bound to loopback, the server works as before"
	| client |
	server start.
	client := ZnClient new
		timeout: 2;
		url: 'http://127.0.0.1:', port printString, '/';
		yourself.
	[ client
		entity: (ZnEntity json: '{"jsonrpc":"2.0","id":1,"method":"tools/list"}');
		post.
	self assert: client response statusLine code equals: 200.
	self assert: (client response contents includesSubstring: 'evaluate') ]
		ensure: [ client close ]
]

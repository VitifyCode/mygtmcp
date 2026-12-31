"
The MCP server behind `ClaudeMcpServer`.

A `GtLMcpServer` whose tools report their failures the MCP way: a tool that raises an error answers a `tools/call` result with `isError: true` and the error text, so the client (and the LLM driving it) sees what went wrong. Plain `GtLMcpServer` answers such a call with an HTTP 400 instead.

In debug mode (`setDebug`) the error is passed on so it can be debugged in the image.

It listens on the loopback address only, so that only processes on this machine can reach it. `GtLMcpServer` listens on every network interface, and this server executes whatever it is sent. `listenOnAllInterfaces`, before `start`, opts out for setups where the client is on another machine or outside the container.
"
Class {
	#name : 'ClaudeGtLMcpServer',
	#superclass : 'GtLMcpServer',
	#instVars : [
		'allInterfaces'
	],
	#category : 'Claude-MCP',
	#package : 'Claude-MCP'
}

{ #category : 'accessing' }
ClaudeGtLMcpServer >> clearErrors [
	errors lock: [ :aCollection | aCollection removeAll ]
]

{ #category : 'accessing' }
ClaudeGtLMcpServer >> listenOnAllInterfaces [
	"Takes effect at the next start. Anyone who can reach the port can then execute code here."
	allInterfaces := true
]

{ #category : 'accessing' }
ClaudeGtLMcpServer >> listenOnLoopbackOnly [
	"The default. Takes effect at the next start."
	allInterfaces := false
]

{ #category : 'testing' }
ClaudeGtLMcpServer >> listensOnLoopbackOnly [
	"nil in an instance saved before this choice existed: the safe default"
	^ allInterfaces ~= true
]

{ #category : 'handlers' }
ClaudeGtLMcpServer >> handleToolsCall: aJsonRpc [
	^ [ super handleToolsCall: aJsonRpc ]
		on: Error
		do: [ :anError |
			self isDebug ifTrue: [ anError pass ].
			self privateAddErrorRecord: (GtLMcpServerRequestHandlerErrorRecord
				forException: anError
				jsonRpc: aJsonRpc
				request: nil
				response: nil).
			self toolCallErrorResultFor: anError ]
]

{ #category : 'actions' }
ClaudeGtLMcpServer >> start [
	"GtLMcpServer creates its HTTP server inside start, on every interface. Start it
	 again on the loopback address unless asked otherwise."
	super start.
	self listensOnLoopbackOnly ifFalse: [ ^ self ].
	server stop.
	server bindingAddress: NetNameResolver loopBackAddress.
	server start
]

{ #category : 'handlers' }
ClaudeGtLMcpServer >> toolCallErrorResultFor: anError [
	^ { 'content' -> { { 'type' -> 'text'.
				'text' -> (self toolCallErrorTextFor: anError) } asDictionary } asArray.
		'isError' -> true } asDictionary
]

{ #category : 'handlers' }
ClaudeGtLMcpServer >> toolCallErrorTextFor: anError [
	"Callers look for 'Error: ' at its start"
	^ 'Error: ' , anError class name , ' - ' , anError messageText asString
]

{ #category : 'handlers' }
ClaudeGtLMcpServer >> toolCallResultForException: aFrozenException ofTool: aTool toolMessage: aToolMessage jsonRpc: aJsonRpc [
	"GT after v1.1.721 catches a tool's error before #handleToolsCall: sees it, and sends this for the result. Its own answers the inspector JSON of the exception; ours is the same text on every GT."
	| output |
	output := ClaudeMcpTextResult new model: (self toolCallErrorTextFor: aFrozenException); yourself.
	aToolMessage toolCall updateResult: output.
	aToolMessage output: output.
	self recordException: aFrozenException ofToolMessage: aToolMessage jsonRpc: aJsonRpc.
	^ self toolCallErrorResultFor: aFrozenException
]

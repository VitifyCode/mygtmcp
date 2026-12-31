"
The result of a `ClaudeMcpTextTool`: serializes for an MCP response as a single text content item holding the result string.

GT up to v1.1.721 sends #serializeForMCPResponseOutput. Later versions let the server choose how results are written and send #serializeForMCPResponseOutputUsing:; without it, their answer to a call of a text tool is empty.
"
Class {
	#name : 'ClaudeMcpTextResult',
	#superclass : 'GtLWrappedObjectModel',
	#category : 'Claude-MCP',
	#package : 'Claude-MCP'
}

{ #category : 'serialization' }
ClaudeMcpTextResult >> serializeForMCPResponseOutput [
	^ { { 'type' -> 'text'.
		'text' -> (model isString ifTrue: [ model ] ifFalse: [ model printString ]) } asDictionary }
]

{ #category : 'serialization' }
ClaudeMcpTextResult >> serializeForMCPResponseOutputUsing: aToolResultSerializer [
	"The text is sent as it is, whatever the server writes other results with"
	^ self serializeForMCPResponseOutput
]

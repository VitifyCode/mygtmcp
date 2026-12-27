"
Signalled by the MCP `evaluate` tool when a script's answer is an error `AgentResult`: the way a tool of `ClaudeGtLMcpServer` gets `isError` set on its result. Its message is the result's text, and `result` is the `AgentResult`.

Nothing of the script is in it: the script's own exception was handled, and summarised, inside `AgentScriptEvaluator`.
"
Class {
	#name : 'AgentScriptFailure',
	#superclass : 'Error',
	#instVars : [
		'result'
	],
	#category : 'VitifyCode-AgentApi',
	#package : 'VitifyCode-AgentApi'
}

{ #category : 'signalling' }
AgentScriptFailure class >> signalFor: anAgentResult [
	"Signal that a script answered this error result"
	^ self new
		result: anAgentResult;
		signal: anAgentResult text
]

{ #category : 'accessing' }
AgentScriptFailure >> result [
	"The error AgentResult the script was answered with"
	^ result
]

{ #category : 'accessing' }
AgentScriptFailure >> result: anAgentResult [
	"Keep the error AgentResult the script was answered with"
	result := anAgentResult
]

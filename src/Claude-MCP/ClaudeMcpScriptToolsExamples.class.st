"
Code mode: the MCP tools of `ClaudeMcpServer` are callable from a script, through `AgentApi>>tool:with:`, with the names and arguments they have as MCP tools. The script runs the tool's own block, so a tool and its script form cannot drift apart.

Also pins `findInSource`, the tool that searches method sources for a text.
"
Class {
	#name : 'ClaudeMcpScriptToolsExamples',
	#superclass : 'Object',
	#category : 'Claude-MCP',
	#package : 'Claude-MCP'
}

{ #category : 'examples' }
ClaudeMcpScriptToolsExamples >> evaluateIsRefused [
	"A script is already inside evaluate: calling it again is refused with what to do instead"
	<gtExample>
	| result |
	result := AgentApi new tool: 'evaluate' with: { 'expression' -> '3 + 4' }.
	self assert: result isError.
	self assert: result text equals: 'evaluate is the tool this script runs in: write the code in the script'.
	^ result
]

{ #category : 'examples' }
ClaudeMcpScriptToolsExamples >> findInSourceListsMethods [
	"findInSource answers the methods whose source contains the text, one Class>>#selector per line, in the project's packages unless a package pattern is given"
	<gtExample>
	| api everywhere scoped none |
	api := AgentApi new.
	everywhere := api tool: 'findInSource' with: { 'text' -> 'knownSendersOfArea'. 'scope' -> '' }.
	scoped := api tool: 'findInSource' with: { 'text' -> 'knownSendersOfArea'. 'scope' -> 'VitifyCode-AgentApi-Fixtures' }.
	none := api tool: 'findInSource' with: { 'text' -> ('zzNoMethodSaysThis', 'AtAll'). 'scope' -> '' }.
	self assert: everywhere isError not.
	self assert: (everywhere text lines includes: 'AgentFixture class>>#knownSendersOfArea').
	self assert: (everywhere text lines anySatisfy: [ :each | each beginsWith: 'AgentFixtureExamples>>#' ]).
	self assert: scoped text lines asArray equals: #('AgentFixture class>>#knownSendersOfArea').
	"The text is put together here so that this method's own source does not contain it"
	self assert: none text equals: 'No method contains: ', 'zzNoMethodSaysThis', 'AtAll'.
	^ everywhere
]

{ #category : 'examples' }
ClaudeMcpScriptToolsExamples >> getReferencesAnswersItsRefusals [
	"An unknown class and an invalid type are answers of getReferences, as its description says, and not a BlockCannotReturn"
	<gtExample>
	| api unknown invalid found |
	api := AgentApi new.
	unknown := api tool: 'getReferences' with: { 'name' -> 'NoSuchClassAnywhere'. 'type' -> 'class' }.
	invalid := api tool: 'getReferences' with: { 'name' -> 'area'. 'type' -> 'method' }.
	found := api tool: 'getReferences' with: { 'name' -> 'AgentFixtureCircle'. 'type' -> 'class' }.
	self assert: unknown text equals: 'Class not found: NoSuchClassAnywhere'.
	self assert: (invalid text beginsWith: 'Invalid type: method').
	self assert: (found text includesSubstring: '>>#').
	^ found
]

{ #category : 'examples' }
ClaudeMcpScriptToolsExamples >> scriptToolAnswersWhatTheMcpToolAnswers [
	"The script form runs the MCP tool's own block: same arguments, same text"
	<gtExample>
	| result |
	result := AgentApi new tool: 'getMethodSource' with: { 'methodReference' -> 'AgentFixtureCircle>>#area' }.
	self assert: result class equals: AgentResult.
	self assert: result isError not.
	self assert: result text equals: (AgentFixtureCircle >> #area) sourceCode.
	^ result
]

{ #category : 'examples' }
ClaudeMcpScriptToolsExamples >> toolFailureIsAnErrorAnswer [
	"A tool that fails, here for want of its arguments, is an error answer naming the tool, not an exception in the script"
	<gtExample>
	| result |
	result := AgentApi new tool: 'getReferences' with: #().
	self assert: result isError.
	self assert: (result text beginsWith: 'getReferences failed: ').
	^ result
]

{ #category : 'examples' }
ClaudeMcpScriptToolsExamples >> unknownToolListsTheTools [
	"An unknown name is answered with every tool a script can call: all the server's tools but evaluate"
	<gtExample>
	| result names |
	result := AgentApi new tool: 'noSuchTool' with: #().
	names := (ClaudeMcpServer forScripts toolNames) copyWithout: 'evaluate'.
	self assert: result isError.
	self assert: (result text beginsWith: 'unknown tool: noSuchTool. Tools: ').
	self assert: names size >= 13.
	names do: [ :each | self assert: (result text includesSubstring: each) ].
	self assert: (names includes: 'findInSource').
	self assert: (result text includesSubstring: 'evaluate') not.
	^ result
]

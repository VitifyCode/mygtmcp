"
An MCP (Model Context Protocol) server that exposes Glamorous Toolkit capabilities as tools for Claude and other LLM clients.

ClaudeMcpServer wraps a ClaudeGtLMcpServer (a GtLMcpServer) and registers a set of tools that allow an LLM to interact with the GT environment: evaluating Smalltalk code, browsing classes and methods, managing Lepiter knowledge base pages, and more.

## Quick Start

Start a server on a given port:

```
server := ClaudeMcpServer startOnPort: 8200.
```

Or create and configure before starting:

```
server := ClaudeMcpServer new.
server port: 8100.
server maxLength: 5000.
server start.
```

Stop the server when done:

```
server stop.
```

## Configuration

- `port:` — sets the HTTP port the MCP server listens on.
- `maxLength:` — sets the maximum character length for tool result strings (default: 2000).
- `evaluateTimeout:` — a `Duration` after which the `evaluate` tool stops a script that is still running (default: `AgentScriptEvaluator defaultTimeout`, twenty minutes).

## Available Tools

The server registers the following tools via `addAllTools`:

**Code browsing**
- `getImplementors` — find implementors of a method name.
- `getMethodSource` — get the source code of a method by reference (e.g. `ClassName>>#method`).
- `getPackageInfo` — list classes and methods in a package.
- `getExamples` — list gtExample methods for a class or package.

**Code editing**
- `defineClass` — define a new class.
- `defineMethod` — define or update a method on a class.
- `findInSource` — find the methods whose source contains a text.
- `evaluate` — evaluate a Smalltalk script and return its last value. The work is `AgentScriptEvaluator`'s: errors, halts, warnings and syntax errors come back flagged as errors, a stuck script is stopped at `evaluateTimeout`, and every call gets an answer. `docs/AGENT-API.md` is the guide for agents.

**Lepiter knowledge base**
- `listPages` — list all Lepiter pages.
- `readPage` — read a page by title.
- `readSnippet` — read a snippet by UID.
- `updateSnippet` — update a snippet's content.
- `addSnippet` — add a new snippet to a page.

## Instance Variables

- `server` — the underlying `ClaudeGtLMcpServer` instance.
- `maxLength` — maximum character length for truncating tool output (default 2000).
- `evaluateTimeout` — how long the `evaluate` tool lets a script run; nil means the default.

"
Class {
	#name : 'ClaudeMcpServer',
	#superclass : 'Object',
	#instVars : [
		'server',
		'maxLength',
		'announcer',
		'evaluateTimeout'
	],
	#classInstVars : [
		'DefaultInstance'
	],
	#category : 'Claude-MCP',
	#package : 'Claude-MCP'
}

{ #category : 'instance creation' }
ClaudeMcpServer class >> forScripts [
	"A server that is not started, with every tool, for AgentApi>>tool:with: to run a tool's block from a script. Its answers are cut at 8000 characters, the most an AgentResult holds."
	^ self new
		maxLength: 8000;
		addAllTools;
		yourself
]

{ #category : 'accessing' }
ClaudeMcpServer class >> default [
	^ DefaultInstance ifNil: [ DefaultInstance := self new ]
]

{ #category : 'class initialization' }
ClaudeMcpServer class >> initialize [
	"Loading this code over an image whose default instance wraps an older server class
	 (GtMcpServer, gone since GT v1.1.627) drops that default; the next #default builds
	 a fresh one."
	(DefaultInstance notNil and: [ (DefaultInstance server isKindOf: ClaudeGtLMcpServer) not ])
		ifTrue: [ self resetDefault ]
]

{ #category : 'accessing' }
ClaudeMcpServer class >> resetDefault [
	DefaultInstance ifNotNil: [ :inst | 
		[ inst stop ] on: Error do: [ "ignore" ] ].
	DefaultInstance := nil
]

{ #category : 'instance creation' }
ClaudeMcpServer class >> startOnPort: aPort [
	^ self new
		port: aPort;
		start;
		yourself
]

{ #category : 'accessing' }
ClaudeMcpServer >> acpServerEntry [
	"Return an ACP-compatible mcpServers array for this server."
	^ { Dictionary new
		at: 'name' put: 'gt-image';
		at: 'type' put: 'http';
		at: 'url' put: 'http://localhost:', self port asString, '/';
		at: 'headers' put: #();
		yourself }
]

{ #category : 'tools' }
ClaudeMcpServer >> addAddSnippetTool [
	self addTool: (ClaudeMcpTextTool new
		name: 'addSnippet';
		parameters: {'pageTitle'. 'content'. 'snippetType'};
		description: 'Adds a new snippet to a Lepiter page. snippetType can be "text" or "pharo". Returns the new snippet UID.';
		block: [ :functionCall |
			| db page args content snippetType snippet |
			args := functionCall arguments.
			db := LeDatabasesRegistry default defaultLogicalDatabase.
			page := db pageNamed: (args at: 'pageTitle') ifAbsent: [
				| newPage |
				newPage := LePage named: (args at: 'pageTitle').
				db addPage: newPage.
				newPage ].
			content := args at: 'content'.
			snippetType := args at: 'snippetType' ifAbsent: ['text'].
			snippet := snippetType = 'pharo'
				ifTrue: [LePharoSnippet code: content]
				ifFalse: [LeTextSnippet string: content].
			page addSnippet: snippet.
			'Added snippet: ', snippet uid asString ])
]

{ #category : 'tool registration' }
ClaudeMcpServer >> addAllTools [
	self addGetImplementorsTool.
	self addGetMethodSourceTool.
	self addDefineClassTool.
	self addDefineMethodTool.
	self addEvaluateTool.
	self addFindInSourceTool.
	self addGetPackageInfoTool.
	self addGetExamplesTool.
	self addListPagesTool.
	self addReadPageTool.
	self addReadSnippetTool.
	self addUpdateSnippetTool.
	self addAddSnippetTool.
	self addGetReferencesTool
]

{ #category : 'tools' }
ClaudeMcpServer >> addDefineClassTool [
	self addTool: (ClaudeMcpTextTool new
		name: 'defineClass';
		parameters: {'superclassName'. 'className'. 'instanceVariableNames'. 'package'};
		description: 'Defines a new class. superclassName is the parent class (e.g., "Object"), className is the new class name, instanceVariableNames is a space-separated string of ivar names, package is the package name.';
		block: [ :functionCall |
			| args superclassName |
			args := functionCall arguments.
			superclassName := (args at: 'superclassName') asSymbol.
			(Smalltalk globals includesKey: superclassName)
				ifFalse: [ 'Superclass not found: ', superclassName ]
				ifTrue: [
					(Smalltalk globals at: superclassName)
						subclass: (args at: 'className') asSymbol
						instanceVariableNames: (args at: 'instanceVariableNames' ifAbsent: [ '' ])
						classVariableNames: ''
						package: (args at: 'package').
					'Class defined: ', (args at: 'className') ] ])
]

{ #category : 'tools' }
ClaudeMcpServer >> addDefineMethodTool [
	self addTool: (ClaudeMcpTextTool new
		name: 'defineMethod';
		parameters: {'className'. 'sourceCode'. 'protocol'};
		description: 'Defines or updates a method on a class. For class-side methods, append " class" to className (e.g., "MyClass class"). The sourceCode should be the complete method source including the selector.';
		block: [ :functionCall |
			| args className sourceCode protocol theClass isClassSide |
			args := functionCall arguments.
			className := args at: 'className'.
			sourceCode := args at: 'sourceCode'.
			protocol := args at: 'protocol' ifAbsent: [ 'api' ].
			isClassSide := className endsWith: ' class'.
			isClassSide ifTrue: [ className := className allButLast: 6 ].
			(Smalltalk globals includesKey: className asSymbol)
				ifFalse: [ 'Class not found: ', className ]
				ifTrue: [
					theClass := Smalltalk globals at: className asSymbol.
					isClassSide ifTrue: [ theClass := theClass class ].
					theClass compile: sourceCode classified: protocol.
					'Method defined: ', theClass name, '>>#', (sourceCode lines first copyUpTo: Character cr) ] ])
]

{ #category : 'tools' }
ClaudeMcpServer >> addEvaluateTool [
	"The logic is AgentScriptEvaluator's: nothing the script does escapes or hangs, and the answer is an AgentResult. Its text is the tool's answer; an error one is signalled, which is how a tool of ClaudeGtLMcpServer gets isError set"
	self addTool: (ClaudeMcpTextTool new
		name: 'evaluate';
		parameters: {'expression'. 'maxLength'};
		description: 'Evaluates a Smalltalk script and returns the printString of its last value, cut at maxLength characters (2000 is usual, 8000 the most). A script can ask AgentApi about the code, several questions at once (AgentApi new sendersOf: #foo limit: 10; see docs/AGENT-API.md or AgentScriptEvaluator agentGuide): a last value that is an AgentResult is returned as its text. An error, a Halt, a Warning, a syntax error, a question to the user or a script still running at the server''s timeout is answered with isError set and a short text saying what happened; no call is left without an answer.';
		block: [ :functionCall |
			| args |
			args := functionCall arguments.
			self evaluateToolAnswerFor: (AgentScriptEvaluator new
				maxLength: (args at: 'maxLength' ifAbsent: [ maxLength ]) asNumber;
				timeout: self evaluateTimeout;
				evaluate: (args at: 'expression')) ])
]

{ #category : 'tools' }
ClaudeMcpServer >> addGetExamplesTool [
	self addTool: (ClaudeMcpTextTool new
		name: 'getExamples';
		parameters: {'name'. 'type'};
		description: 'Gets gtExample methods. Type can be "class" (examples defined in that class, including inherited) or "package" (all examples in package). Returns method names and first lines of code.';
		block: [ :functionCall |
			| args name type examples |
			args := functionCall arguments.
			name := args at: 'name'.
			type := args at: 'type' ifAbsent: [ 'class' ].
			[ examples := type = 'package'
				ifTrue: [ | pkg |
					pkg := self packageOrganizer packageNamed: name asSymbol.
					pkg definedClasses flatCollect: [:cls |
						(cls methods, cls class methods) select: [:m | m hasPragmaNamed: #gtExample ]]]
				ifFalse: [ | cls |
					cls := Smalltalk globals at: name asSymbol.
					((Pragma allNamed: #gtExample from: cls to: Object),
					 (Pragma allNamed: #gtExample from: cls class to: Object class))
						reject: [:p | p method methodClass instanceSide == Object]
						thenCollect: [:p | p method]] ]
				on: Error
				do: [ :e | examples := nil ].
			examples
				ifNil: [ 'Not found: ', name, ' (type: ', type, ')' ]
				ifNotNil: [
					String streamContents: [:s |
						s nextPutAll: 'Examples: '; nextPutAll: examples size asString; cr; cr.
						examples do: [:m |
							s nextPutAll: m methodClass name; nextPutAll: '>>#'; nextPutAll: m selector; cr.
							s nextPutAll: '  '; nextPutAll: (m sourceCode lines first: (3 min: m sourceCode lines size)) asString; cr; cr ]] ] ])
]

{ #category : 'tools' }
ClaudeMcpServer >> addFindInSourceTool [
	self addTool: (ClaudeMcpTextTool new
		name: 'findInSource';
		parameters: {'text'. 'scope'};
		description: 'Finds the methods whose source contains a text. text is the text to look for, case-sensitive. scope is a package name or a pattern with a star (e.g. "VitifyCode-Pms-*", or "*" for the whole image, which is slow), or an empty string for the project packages (everything outside the Glamorous Toolkit and Pharo distribution). Returns one ClassName>>#selector per line, at most 200.';
		block: [ :functionCall |
			| args text scope packages found |
			args := functionCall arguments.
			text := (args at: 'text') asString.
			scope := (args at: 'scope' ifAbsent: [ '' ]) ifNil: [ '' ].
			packages := scope isEmpty
				ifTrue: [ PackageOrganizer default packages select: [ :each | AgentProjectPackages default isProject: each ] ]
				ifFalse: [ PackageOrganizer default packages select: [ :each | scope match: each name ] ].
			found := ((packages flatCollect: [ :each | each methods ])
				select: [ :each | each sourceCode includesSubstring: text ])
				collect: [ :each | each methodClass name, '>>#', each selector ].
			found := found asSet asSortedCollection asArray.
			found isEmpty
				ifTrue: [ 'No method contains: ', text ]
				ifFalse: [
					(String lf join: (found first: (200 min: found size))),
						(found size > 200
							ifTrue: [ String lf, '... ', (found size - 200) printString, ' more: narrow the scope or the text' ]
							ifFalse: [ '' ]) ] ])
]

{ #category : 'tools' }
ClaudeMcpServer >> addGetImplementorsTool [
	self addTool: (ClaudeMcpTextTool new
		name: 'getImplementors';
		parameters: {'methodName'};
		description: 'Gets a method by name and returns a list of methods that implement it.';
		block: [ :functionCall |
			[ Character cr join:
				(functionCall anyArgument asSymbol gtImplementors result toArray wait
					collect: #name) ]
				on: Error
				do: [ :e | 'Error looking up implementors: ', e messageText ] ])
]

{ #category : 'tools' }
ClaudeMcpServer >> addGetMethodSourceTool [
	self addTool: (ClaudeMcpTextTool new
		name: 'getMethodSource';
		parameters: {'methodReference'};
		description: 'Gets the source code for a method. Takes a method reference in the format "ClassName>>#methodName" for instance methods or "ClassName class>>#methodName" for class methods.';
		block: [ :functionCall |
			| ref parts className selector theClass isClassSide |
			ref := functionCall anyArgument.
			parts := ref splitOn: '>>#'.
			parts size = 2
				ifFalse: [ 'Invalid format. Use ClassName>>#method or ClassName class>>#method' ]
				ifTrue: [
					className := parts first.
					selector := parts second asSymbol.
					isClassSide := className endsWith: ' class'.
					isClassSide ifTrue: [ className := className allButLast: 6 ].
					(Smalltalk globals includesKey: className asSymbol)
						ifFalse: [ 'Class not found: ', className ]
						ifTrue: [
							theClass := Smalltalk globals at: className asSymbol.
							isClassSide ifTrue: [ theClass := theClass class ].
							(theClass includesSelector: selector)
								ifFalse: [ 'Method not found: ', ref ]
								ifTrue: [ (theClass >> selector) sourceCode ] ] ] ])
]

{ #category : 'tools' }
ClaudeMcpServer >> addGetPackageInfoTool [
	self addTool: (ClaudeMcpTextTool new
		name: 'getPackageInfo';
		parameters: {'packageName'};
		description: 'Gets information about a package: its classes and their methods.';
		block: [ :functionCall |
			| pkgName pkg classes output |
			pkgName := functionCall anyArgument asSymbol.
			[ pkg := self packageOrganizer packageNamed: pkgName ]
				on: Error
				do: [ :e | pkg := nil ].
			pkg
				ifNil: [ 'Package not found: ', pkgName ]
				ifNotNil: [
					classes := pkg definedClasses sorted: [:a :b | a name < b name].
					String streamContents: [:s |
						s nextPutAll: 'Package: '; nextPutAll: pkg name; cr.
						s nextPutAll: 'Classes: '; nextPutAll: classes size asString; cr; cr.
						classes do: [:cls |
							s nextPutAll: cls name; cr.
							s nextPutAll: '  superclass: '; nextPutAll: cls superclass name; cr.
							s nextPutAll: '  ivars: '; nextPutAll: cls instVarNames printString; cr.
							s nextPutAll: '  methods: '; nextPutAll: cls methods size asString; cr ]] ] ])
]

{ #category : 'tools' }
ClaudeMcpServer >> addGetReferencesTool [
	self addTool: (ClaudeMcpTextTool new
		name: 'getReferences';
		parameters: {'name'. 'type'};
		description: 'Gets references to a name. Type can be "class" (all references to a class) or "selector" (all senders of a selector). Returns a list of method references.';
		block: [ :functionCall |
			| args name type |
			args := functionCall arguments.
			name := args at: 'name'.
			type := args at: 'type'.
			"No ^ in here: this method has returned long before the block runs, so a ^ would raise BlockCannotReturn"
			[ (type = 'class' and: [ (Smalltalk globals includesKey: name asSymbol) not ])
				ifTrue: [ 'Class not found: ', name ]
				ifFalse: [
					(#('class' 'selector') includes: type)
						ifFalse: [ 'Invalid type: ', type, '. Must be "class" or "selector".' ]
						ifTrue: [
							| results |
							results := type = 'class'
								ifTrue: [ SystemNavigation default allReferencesTo: (Smalltalk globals at: name asSymbol) binding ]
								ifFalse: [ SystemNavigation default allSendersOf: name asSymbol ].
							results isEmpty
								ifTrue: [ 'No references found' ]
								ifFalse: [
									Character cr join: (results collect: [ :method |
										method methodClass name, '>>#', method selector ]) ] ] ] ]
				on: Error
				do: [ :e | e return: 'Error finding references: ', e messageText asString ] ])
]

{ #category : 'tools' }
ClaudeMcpServer >> addListPagesTool [
	self addTool: (ClaudeMcpTextTool new
		name: 'listPages';
		parameters: #('query');
		description: 'Lists Lepiter pages with their titles and UIDs. The optional query parameter filters pages by case-insensitive substring match on the title. Without a query, lists all pages (may be truncated).';
		block: [ :functionCall |
			| db pages query |
			db := LeDatabasesRegistry default defaultLogicalDatabase.
			query := functionCall arguments at: 'query' ifAbsent: [ nil ].
			pages := db pages sorted: [ :a :b | a title < b title ].
			(query notNil and: [ query isNotEmpty ]) ifTrue: [
				pages := pages select: [ :page |
					page title asLowercase includesSubstring: query asLowercase ] ].
			String streamContents: [ :s |
				s nextPutAll: 'Pages ('; nextPutAll: pages size asString; nextPutAll: ' results)'; cr; cr.
				pages do: [ :page |
					s nextPutAll: page uid asString; nextPutAll: ' | '; nextPutAll: page title; cr ] ] ])
]

{ #category : 'tools - lepiter' }
ClaudeMcpServer >> addReadPageTool [
	self addTool: (ClaudeMcpTextTool new
		name: 'readPage';
		parameters: {'pageTitle'};
		description: 'Reads a Lepiter page by title. Returns snippets with their UIDs, types, and content.';
		block: [ :functionCall |
			| db page |
			db := LeDatabasesRegistry default defaultLogicalDatabase.
			page := db pages 
				detect: [ :p | p title = functionCall anyArgument ] 
				ifNone: [ nil ].
			page
				ifNil: [ 'Page not found: ', functionCall anyArgument ]
				ifNotNil: [
					String streamContents: [:s |
						s nextPutAll: 'Page: '; nextPutAll: page title; cr.
						s nextPutAll: 'UID: '; nextPutAll: page uid asString; cr.
						s nextPutAll: 'Snippets: '; nextPutAll: page children size asString; cr; cr.
						page children withIndexDo: [:snippet :idx |
							s nextPutAll: idx asString; nextPutAll: '. '.
							s nextPutAll: '['; nextPutAll: snippet class name; nextPutAll: ']'; cr.
							s nextPutAll: '   UID: '; nextPutAll: snippet uid asString; cr.
							s nextPutAll: '   Content: '; nextPutAll: (snippet isTextualSnippet 
								ifTrue: [snippet string] 
								ifFalse: ['(non-textual snippet)']); cr; cr ]] ] ])
]

{ #category : 'tools' }
ClaudeMcpServer >> addReadSnippetTool [
	self addTool: (ClaudeMcpTextTool new
		name: 'readSnippet';
		parameters: {'snippetUid'};
		description: 'Reads a specific Lepiter snippet by UID. Returns full content.';
		block: [ :functionCall |
			| db snippet uid |
			uid := LeUID new uidString: functionCall anyArgument.
			db := LeDatabasesRegistry default defaultLogicalDatabase.
			[ snippet := db snippetWithUID: uid ]
				on: Error
				do: [ :e | snippet := nil ].
			snippet
				ifNil: [ 'Snippet not found for UID: ', functionCall anyArgument ]
				ifNotNil: [
					String streamContents: [:s |
						s nextPutAll: 'Type: '; nextPutAll: snippet class name; cr.
						s nextPutAll: 'UID: '; nextPutAll: snippet uid asString; cr; cr.
						s nextPutAll: 'Content:'; cr.
						s nextPutAll: (snippet isTextualSnippet 
							ifTrue: [snippet string] 
							ifFalse: ['(non-textual snippet)'])] ] ])
]

{ #category : 'tools' }
ClaudeMcpServer >> addTool: aFunctionTool [
        "Wrap the tool's block so the result is always truncated before being returned."
        | originalBlock |
        originalBlock := aFunctionTool block.
        aFunctionTool block: [ :call | self truncate: (originalBlock value: call) ].
        server addTool: aFunctionTool
]

{ #category : 'tools' }
ClaudeMcpServer >> addUpdateSnippetTool [
	self addTool: (ClaudeMcpTextTool new
		name: 'updateSnippet';
		parameters: {'snippetUid'. 'content'};
		description: 'Updates a Lepiter snippet content by UID. Only works for textual snippets.';
		block: [ :functionCall |
			| db snippet uid args content |
			args := functionCall arguments.
			uid := LeUID new uidString: (args at: 'snippetUid').
			content := args at: 'content'.
			db := LeDatabasesRegistry default defaultLogicalDatabase.
			[ snippet := db snippetWithUID: uid ]
				on: Error
				do: [ :e | snippet := nil ].
			snippet
				ifNil: [ 'Snippet not found for UID: ', (args at: 'snippetUid') ]
				ifNotNil: [
					snippet isTextualSnippet
						ifFalse: [ 'Error: Cannot update non-textual snippet (', snippet class name, ')' ]
						ifTrue: [
							snippet updateString: content.
							'Updated snippet: ', snippet uid asString ] ] ])
]

{ #category : 'accessing' }
ClaudeMcpServer >> announcer [
	^ announcer ifNil: [ announcer := Announcer new ]
]

{ #category : 'actions' }
ClaudeMcpServer >> ensureRunning [
	"Start the MCP server if it is not already running."
	self isRunning ifFalse: [ self start ]
]

{ #category : 'accessing' }
ClaudeMcpServer >> evaluateTimeout [
	"The Duration after which the evaluate tool stops a script that is still running. nil in an instance saved before this choice existed: the default"
	^ evaluateTimeout ifNil: [ AgentScriptEvaluator defaultTimeout ]
]

{ #category : 'accessing' }
ClaudeMcpServer >> evaluateTimeout: aDuration [
	"Takes effect at the next evaluate call"
	evaluateTimeout := aDuration
]

{ #category : 'private' }
ClaudeMcpServer >> evaluateToolAnswerFor: anAgentResult [
	"The text of the result. An error result is signalled, and ClaudeGtLMcpServer answers it with isError set. In debug mode that server passes errors on to a debugger, which is of no use for an error that was already handled inside the script, so there the text is answered as it was before: starting with 'Error: ', not flagged"
	anAgentResult isError ifFalse: [ ^ anAgentResult text ].
	server isDebug == true ifTrue: [ ^ 'Error: ' , anAgentResult text ].
	^ AgentScriptFailure signalFor: anAgentResult
]

{ #category : 'gt-actions' }
ClaudeMcpServer >> gtClearHistoryActionFor: anAction [
	<gtAction>
	^ anAction button
		priority: 5;
		icon: BrGlamorousVectorIcons cancel;
		tooltip: 'Clear history and tool usage stats';
		action: [ :aButton |
			server clearHistory.
			aButton phlow fireToolUpdateWish ]
]

{ #category : 'gt-views' }
ClaudeMcpServer >> gtHistoryFor: aView [
	<gtView>
	^ aView forward
		title: 'History';
		priority: 5;
		object: [ server ];
		view: #gtHistoryFor:
]

{ #category : 'gt-actions' }
ClaudeMcpServer >> gtInspectServerActionFor: anAction [
	<gtAction>
	^ anAction button
		priority: 10;
		icon: BrGlamorousVectorIcons inspect;
		tooltip: 'Inspect MCP server';
		action: [ :aButton | aButton phlow spawnObject: server ]
]

{ #category : 'gt-views' }
ClaudeMcpServer >> gtLiveLogFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Live log';
		priority: 4;
		items: [ self parsedHistory reversed ];
		column: '#' text: [ :each :idx | idx ] width: 40;
		column: 'Tool' text: [ :each | each at: #toolName ] width: 130;
		column: 'Arguments' text: [ :each |
			| args |
			args := each at: #arguments.
			args isDictionary
				ifTrue: [ 
					(', ' join: (args associations collect: [ :a |
						a key, ': ', (a value asString truncateTo: 40) ])) truncateTo: 120 ]
				ifFalse: [ args asString truncateTo: 120 ] ];
		column: 'Error' text: [ :each |
			(each at: #isError)
				ifTrue: [ 'Yes' ]
				ifFalse: [ '' ] ] width: 50;
		actionUpdateButton
]

{ #category : 'gt-views' }
ClaudeMcpServer >> gtOverviewFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Overview';
		priority: 1;
		items: [
			| znServer isRunning |
			znServer := server instVarNamed: 'server'.
			isRunning := znServer notNil and: [ znServer isRunning ].
			{
				'Status' -> (isRunning ifTrue: [ 'Running' ] ifFalse: [ 'Stopped' ]).
				'Port' -> server port.
				'Max length' -> maxLength.
				'Tools' -> server tools size.
				'Debug' -> server isDebug
			} ];
		column: 'Property' text: [ :assoc | assoc key ];
		column: 'Value' text: [ :assoc | assoc value ]
]

{ #category : 'gt-actions' }
ClaudeMcpServer >> gtStartStopActionFor: anAction [
	<gtAction>
	^ anAction button
		priority: 1;
		icon: BrGlamorousVectorIcons play;
		tooltip: 'Start/Stop server';
		action: [ :aButton :aTab |
			| znServer isRunning |
			znServer := server instVarNamed: 'server'.
			isRunning := znServer notNil and: [ znServer isRunning ].
			isRunning
				ifTrue: [ self stop ]
				ifFalse: [ self start ].
			aButton phlow fireToolUpdateWish ]
]

{ #category : 'gt-views' }
ClaudeMcpServer >> gtToolUsageFor: aView [
	<gtView>
	^ aView explicit
		title: 'Tool usage';
		priority: 3;
		stencil: [ | parsed counts toolCounts theData maxCount |
			parsed := self parsedHistory.
			parsed
				ifEmpty: [ BrLabel new
						aptitude: BrGlamorousLabelAptitude new;
						text: 'No history yet' ]
				ifNotEmpty: [ counts := Dictionary new.
					parsed
						do: [ :each | 
							| name |
							name := each at: #toolName.
							counts at: name put: (counts at: name ifAbsent: [ 0 ]) + 1 ].
					toolCounts := counts associations sorted: [ :a :b | a value > b value ].
					theData := GtPlotterDataGroup new values: toolCounts.
					theData := theData labelled: [ :each | each key ].
					theData := theData
							background: [ :each | 
								Color
									r: 66
									g: 188
									b: 238
									range: 255 ].
					maxCount := toolCounts first value.
					GtPlotterHorizontalBarChart new
						barLabelSpacing: 150;
						barWidthScale: (GtPlotterLinearScale new domainFrom: 0 to: maxCount);
						barWidthData: [ :each | each value ];
						amountOfTicks: (maxCount min: 10);
						tickLabelFormat: [ :val | val truncated asString ];
						barElement: [ :aGtPlotterContext | 
							BlElement new
								aptitude: ((BrGlamorousWithExplicitTooltipAptitude
										text: aGtPlotterContext originalValue key , ': '
												, aGtPlotterContext originalValue value asString)
										hideDelay: 0;
										showDelay: 0) ];
						with: theData ] ]
]

{ #category : 'gt-views' }
ClaudeMcpServer >> gtToolsFor: aView [
	<gtView>
	server tools ifEmpty: [ ^ aView empty ].
	^ aView forward
		title: 'Tools';
		priority: 2;
		object: [ server tools ];
		view: #gtItemsFor:
]

{ #category : 'initialization' }
ClaudeMcpServer >> initialize [
	super initialize.
	maxLength := 2000.
	server := ClaudeGtLMcpServer new port: 3030.
]

{ #category : 'testing' }
ClaudeMcpServer >> isRunning [
	^ server isRunning
]

{ #category : 'tools' }
ClaudeMcpServer >> answerOfTool: aToolName arguments: aDictionary [
	"Run the block of one of my tools as a tools/call would, and answer its text. For scripts: AgentApi>>tool:with:. An error of the tool is passed on."
	| tool call |
	tool := server detectToolNamed: aToolName.
	call := GtLFunctionToolCall new
		name: aToolName;
		rawArguments: aDictionary.
	^ (tool performToolCall: call) model asString
]

{ #category : 'accessing' }
ClaudeMcpServer >> maxLength [
	^ maxLength
]

{ #category : 'accessing' }
ClaudeMcpServer >> maxLength: aNumber [
	maxLength := aNumber
]

{ #category : 'private' }
ClaudeMcpServer >> parsedHistory [
	"Parse history into a collection of dictionaries with keys: toolName, arguments, result, isError, message.
	A tool call that raised an error never gets an output, so it reads as an error."
	^ server historySnapshot collect: [ :aToolMessage |
		| toolCall |
		toolCall := aToolMessage toolCall.
		{
			#toolName -> (toolCall ifNil: [ '?' ] ifNotNil: [ toolCall name ]).
			#arguments -> (toolCall ifNil: [ Dictionary new ] ifNotNil: [ toolCall arguments ifNil: [ Dictionary new ] ]).
			#result -> aToolMessage output.
			#isError -> aToolMessage output isNil.
			#message -> aToolMessage
		} asDictionary ]
]

{ #category : 'accessing' }
ClaudeMcpServer >> listenOnAllInterfaces [
	"By default the server listens on the loopback address: only processes on this
	 machine can reach it. Send this before start when the client is on another machine
	 or outside the container. Anyone who can reach the port can then execute code here."
	server listenOnAllInterfaces
]

{ #category : 'accessing' }
ClaudeMcpServer >> listenOnLoopbackOnly [
	server listenOnLoopbackOnly
]

{ #category : 'testing' }
ClaudeMcpServer >> listensOnLoopbackOnly [
	^ server listensOnLoopbackOnly
]

{ #category : 'accessing' }
ClaudeMcpServer >> port [
	^ server port
]

{ #category : 'accessing' }
ClaudeMcpServer >> port: aPort [
	server port: aPort
]

{ #category : 'accessing' }
ClaudeMcpServer >> server [
	^ server
]

{ #category : 'controlling' }
ClaudeMcpServer >> start [
	server tools removeAll.
	self addAllTools.
	server start.
	self announcer announce: ClaudeMcpServerStarted new.
	^ self
]

{ #category : 'controlling' }
ClaudeMcpServer >> stop [
	server stop.
	self announcer announce: ClaudeMcpServerStopped new
]

{ #category : 'tools' }
ClaudeMcpServer >> toolNames [
	"The names of my tools, sorted"
	^ (server tools collect: [ :each | each name ]) asSortedCollection asArray
]

{ #category : 'utilities' }
ClaudeMcpServer >> truncate: aString [
	^ self truncate: aString to: maxLength
]

{ #category : 'utilities' }
ClaudeMcpServer >> truncate: aString to: max [
	^ aString size > max
		ifTrue: [ (aString first: max), '... (truncated, ', (aString size - max) asString, ' more chars)' ]
		ifFalse: [ aString ]
]

{ #category : 'private' }
ClaudeMcpServer >> packageOrganizer [
	"Newer GT (Pharo 12+) renamed RPackageOrganizer to PackageOrganizer; resolve
	 by name at runtime so this compiles against either."
	^ (Smalltalk globals
		at: #RPackageOrganizer
		ifAbsent: [ Smalltalk globals at: #PackageOrganizer ]) default
]

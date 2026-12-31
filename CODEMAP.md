# Code map

(Generated from the code by `AgentCodeMap`. Do not edit by hand.)
(Per class: name < superclass: start of its comment; then its selectors, class side and instance side.)

## BaselineOfMyGtMcp (1 class)

BaselineOfMyGtMcp < BaselineOf: (no comment)
  class: loadLepiter
  inst: baseline:

## Claude-MCP (12 classes, 1 extended)

ClaudeGtLMcpServer < GtLMcpServer: The MCP server behind `ClaudeMcpServer`.
  inst: clearErrors handleToolsCall: listenOnAllInterfaces listenOnLoopbackOnly listensOnLoopbackOnly start toolCallErrorResultFor: toolCallErrorTextFor: ... (+1)
ClaudeGtLMcpServerTest < TestCase: (no comment)
  inst: assertRespondsWithin2Seconds:status: callTool:arguments: setUp tearDown testATextResultGivesItsTextWhicheverWayGtAsksForIt testFailingToolAnswersAnIsErrorResult ... (+5)
ClaudeMcpEvaluateToolTest < TestCase: The `evaluate` tool over HTTP, as an MCP client sees it: the script's answer as plain text, errors flagged with `isError`, a stuck script stopped at the...
  inst: evaluate: evaluate:maxLength: post:params: setUp tearDown testAScriptCanAnswerAnAgentResult testErrorIsFlagged testHaltAndWarningAreAnswered testMaxLengthStillCuts ... (+5)
ClaudeMcpHomeSection < GtHomeMultiCardSection: (no comment)
  inst: defaultPriority sectionTitle serverStatusCard
ClaudeMcpScriptToolsExamples < Object: Code mode: the MCP tools of `ClaudeMcpServer` are callable from a script, through `AgentApi>>tool:with:`, with the names and arguments they have as MCP tools.
  inst: evaluateIsRefused findInSourceListsMethods getReferencesAnswersItsRefusals scriptToolAnswersWhatTheMcpToolAnswers toolFailureIsAnErrorAnswer unknownToolListsTheTools
ClaudeMcpServer < Object: An MCP (Model Context Protocol) server that exposes Glamorous Toolkit capabilities as tools for Claude and other LLM clients.
  class: default forScripts initialize resetDefault startOnPort:
  inst: acpServerEntry addAddSnippetTool addAllTools addDefineClassTool addDefineMethodTool addEvaluateTool addFindInSourceTool addGetExamplesTool addGetImplementorsTool ... (+39)
ClaudeMcpServerBindingTest < TestCase: The server executes whatever it is sent, so who can reach its port is the only protection.
  inst: canConnectTo: otherAddressOfThisMachine setUp tearDown testAllInterfacesIsOptIn testChoiceSurvivesRestart testListensOnLoopbackByDefault testLoopbackOnlyCanBeChosenAgain ... (+2)
ClaudeMcpServerExamples < Object: (no comment)
  inst: exampleEnsureRunningIsIdempotent exampleEnsureRunningStartsStoppedServer exampleIsNotRunningWhenNew exampleIsRunningWhenStarted
ClaudeMcpServerStarted < Announcement: (no comment)
ClaudeMcpServerStopped < Announcement: (no comment)
ClaudeMcpTextResult < GtLWrappedObjectModel: The result of a `ClaudeMcpTextTool`: serializes for an MCP response as a single text content item holding the result string.
  inst: serializeForMCPResponseOutput serializeForMCPResponseOutputUsing:
ClaudeMcpTextTool < GtLFunctionTool: A `GtLFunctionTool` whose result reaches the MCP client as plain text: the string its block answers, as is.
  inst: resultObjectFromDomainObject:
GtHome (extension)
  inst: claudeMcpServerSection

## MyGtMcp (0 classes)

## VitifyCode-AgentApi (18 classes)

AgentApi < Object: The one object an agent's script talks to: twelve selectors, each answering an `AgentResult`.
  inst: classSummaryOf: compile:in:category: contextFor:depth: defineClass:superclass:instanceVariables:package: diffSinceBaseline examplesFor: implementorsOf: privateBehaviorNamed: ... (+11)
AgentChangeBaseline < Object: The baseline of `AgentApi >> diffSinceBaseline`: a snapshot of which methods every class and trait of the image had at one moment, and the list of what differs now.
  class: current hasCurrent reset withFreshDo:
  inst: addChangesOf:since:to: asAgentResult asAgentText changeLines initialize methodsText: take
AgentCodeMap < Object: Writes a short map of the code of some packages, for an agent to read before anything else: `(AgentCodeMap forPackages: #('VitifyCode-AgentApi')) text`.
  class: forPackages: maxLineSize
  inst: classLineFor: cut:to: extensionsOf: headingFor: ownMethodsOf: selectorLine:for: setPackageNames: summaryOf: text writeMethods:on: writePackageNamed:on:
AgentErrorFrameFilter < Object: Reads the stack of an exception and keeps the frames of our own code: the project frames.
  inst: frames initialize isBasePackage: isLast:method: isProjectMethod: labelOf:method: lastMethod: maxFrames: nameOfClass: omittedProjectFrameCount readFrom: systemFrameCount
AgentErrorSelectorHints < Object: What to look at when a message was not understood: the selectors the receiver's class does understand that are close to the one sent, and the classes that...
  class: maxHints
  inst: classesImplementing: closeTo:in: distanceFrom:to: filter filter:
AgentErrorSummary < Object: Turns an exception or a failed example into a short text an agent can act on: what failed, where in our code, and what to look at.
  class: fromExampleResult: fromException: maxFrames receiverTextLimit
  inst: actual asAgentText causeLine closeSelectors errorClassName exampleName expected frames implementorsElsewhere initialize messageText missingSelector notShownLine oneLine:upTo: ... (+10)
AgentLookup < Object: Finds things in the image for `AgentApi`'s lookups and writes the answers: one instance per call.
  inst: classNamed: classSummaryResultOf: closeClassNamesTo: contextResultFor:depth: examplesFor: examplesResultOf: implementorsOf: implementorsResultOf: isProjectPackage: labelOf: ... (+10)
AgentLookupClassSummary < Object: Writes the compact block that describes one class for an agent: its name, superclass, package, comment on one line, variables, subclasses, then the methods of...
  class: of:
  inst: commentLine headerLines lineCountOf: maxCommentSize maxCommentSize: maxNames methodLinesOf:titled: methodNamesOf:titled:upTo: setSubject: subject text textWithNames ... (+2)
AgentLookupPack < Object: Builds the context pack of one class: what `AgentApi>>contextFor:depth:` answers, so that one call replaces a chain of lookups.
  class: lookup:subject:depth:
  inst: body build collaboratorLevels collaboratorsOfAll: collaboratorsTextUpTo: currentText cutListsTo: cutMethodsToFirstNames cutMethodsToNames cutSendersToCounts cutSendersToFirstCounts ... (+30)
AgentLookupSection < Object: One titled part of a context pack (`AgentLookupPack`): a title and the text under it.
  class: titled:text:
  inst: setTitle:text: text text: title writeOn:
AgentProjectPackages < Object: The one rule for what is project code, as opposed to the code that comes with GT and Pharo.
  class: default gtRootBaselineNames reset
  inst: comesWithPharo: computeGtPackageNames gtPackageNames initialize isDistribution: isProject: rememberedNames
AgentResult < Object: What every `AgentApi` call answers, and what the agent reads: a text, whether it is an error, and whether it was cut.
  class: error: maxTextSize notImplemented: sortedLines: text: truncationMark
  inst: beError initialize isError printOn: setText: text truncated
AgentRunOutcome < Object: What happened when one gtExample ran, as a short text an agent can act on.
  class: of:
  inst: asAgentResult asAgentText assertEqualsContext exampleContext isError isFail isPass isTest kind line name printValueOn: reason run setExample: shortPrintOf:max: shortened:max: ... (+2)
AgentRunReport < Object: The answer of `AgentApi >> runExamplesIn:`: several gtExamples run one after the other, in the order of their `Class>>selector` names.
  class: of:titled:
  inst: asAgentResult asAgentText classNameOf: isAllGreen isSlow noun outcomes run: seconds: setTitle: slowText slowThreshold slowThreshold:
AgentScriptEvaluator < Object: Evaluates one Smalltalk script for an agent and answers an `AgentResult`.
  class: agentGuide defaultMaxLength defaultTimeout
  inst: compileErrorTextFor:script: errorResultFor:script: errorTextFor: evaluate: evaluateWithoutTimeout: initialize isCompileError:of: isFailure: isUserRequest: lineFor: lineNumberAt:in: ... (+9)
AgentScriptFailure < Error: Signalled by the MCP `evaluate` tool when a script's answer is an error `AgentResult`: the way a tool of `ClaudeGtLMcpServer` gets `isError` set on its result.
  class: signalFor:
  inst: result result:
AgentTestOutcome < AgentRunOutcome: What happened when one SUnit test ran: an `AgentRunOutcome` whose subject is a `TestCase` instance and not a gtExample.
  inst: exampleContext line name printValueOn: reason run source
AgentTonelExport < Object: Writes the Tonel file of one class from the code in the image, so the files under `src/` are never behind the image: `AgentTonelExport new exportClassNamed:...
  class: directoryForBlock withDirectory:do:
  inst: classNamed: directory: exportClassNamed: exportClassNamed:package: exportMethod: methodsOf:select: nothingExported: sourceDirectoryFor: write:to: writeClass:in: writeExtensionsOf:by:in:

## VitifyCode-AgentApi-Examples (12 classes)

AgentApiDefineClassExamples < Object: `AgentApi>>defineClass:superclass:instanceVariables:package:`: a new class, and a new shape for one that exists.
  inst: classSideIsRefused definesNewClass emptyInstanceVariablesMeansNone invalidNamesAreErrors redefiningKeepsTheRest unknownSuperclassIsAnError
AgentApiExamples < Object: Pins the public protocol of `AgentApi`: twelve selectors and no more.
  inst: apiHasTwelveSelectors
AgentApiLookupExamples < Object: The six lookups of `AgentApi`: senders, implementors, references, examples, a class summary and the context pack that composes them.
  inst: assertProjectLinesFirst: classWithoutExamplesSaysSo contextDepthMustBePositive depthOneHasClassAndSenders depthTwoAddsCollaborators examplesCoveringFixtureClass ... (+24)
AgentApiRunTestsExamples < Object: `AgentApi>>runExample:in:` and `runExamplesIn:` on SUnit tests, and `runExamplesIn:` on more than one class or package.
  inst: greenTestAnswersPass packagePatternRunsEveryMatch packageRunMixesExamplesAndTests redTestAnswersExpectedAndActual severalNamesRunTogether slowRunSaysWhereTheTimeWent ... (+2)
AgentApiWriteRunExamples < Object: The changing and running half of `AgentApi`: `compile:in:category:`, `runExample:in:`, `runExamplesIn:` and `diffSinceBaseline`.
  inst: addedClassIsOneLine addedExampleAppearsInDiff allGreenRunIsOneLine changedMethodAppearsInDiff classRunCountsGreenRedError compilesNewMethod compilesOnTheClassSide ... (+18)
AgentCodeMapExamples < Object: What `AgentCodeMap` writes for a list of packages: one line per class, its selectors under it, the same text every time.
  inst: classLinesOf: fixtureMapText mapHasOneLinePerClass mapIsDeterministic mapIsShortForTheFixture mapListsExtensions mapListsSelectors mapNamesThePackage unknownPackageIsALineNotAnError
AgentErrorSummaryExamples < Object: What a good error summary is: built from a caught exception or a red example result, it says what failed, where in our code, and what to look at.
  inst: * countsRemovedFrames erroringExampleSaysWhatWasRaised exampleResultKeepsTheExampleFrame failedAssertionHasExpectedAndActual fixtureFramesAreProjectFramesWithoutIceberg ... (+22)
AgentFixtureExamples < Object: Pins the facts of the fixture in `VitifyCode-AgentApi-Fixtures`: the other examples assert on them, so they must not drift.
  inst: fixtureHasKnownImplementors fixtureHasKnownSenders fixtureHasOneErroringExample fixtureHasOneGreenExample fixtureHasOneRedExample fixtureHasSixClasses sampleCanvasAddsUp ... (+1)
AgentProjectPackagesExamples < Object: What counts as project code, as opposed to the code that comes with GT and Pharo.
  inst: answerIsRemembered fixtureIsProjectCode gtIsNotProjectCode lookupsAndErrorSummariesAskTheSameRule noPackageIsNotProjectCode pharoIsNotProjectCode projectBaselineIsProjectCode
AgentResultExamples < Object: What every `AgentApi` call answers: text, whether it is an error, whether it was cut.
  inst: errorIsFlagged notImplementedNamesTheSelector shortTextIsKeptWhole sortedListIsDeterministic textIsCappedAtLimit truncatedFlagIsSet
AgentScriptEvaluatorExamples < Object: What an agent gets back when it sends a script to `AgentScriptEvaluator`, the logic behind the MCP `evaluate` tool: the script's last value as an `AgentResult`.
  inst: blockingCallLimitIsDocumented debuggersAndWindows deprecationDoesNotStopTheScript evaluate:with: evaluatesExpression guideExampleScriptRuns guideListsEverySelector ... (+14)
AgentTonelExportExamples < Object: What `AgentTonelExport` writes: the Tonel file of one class, from the code in the image, so that the files an agent reads are never behind the image.
  inst: compileThroughApiRewritesTonelFile compiledMethodAppearsInTonelFile directoryCanBeSetForABlock emptyExtensionFileIsRemoved exportTouchesOnlyChangedClass ... (+8)

## VitifyCode-AgentApi-Fixtures (6 classes)

AgentFixture < Object: The entry point of the fixture: a tiny domain with known facts, for examples of code lookups and example runs to assert on.
  class: classNames implementorsOf: knownImplementorsOfArea knownSendersOfArea scratchClassName scratchPackageName scratchTestClassName sendersOf: withScratchExamplesDo: withScratchTestsDo:
AgentFixtureCanvas < Object: Holds shapes.
  class: sample
  inst: add: initialize largest shapes totalArea
AgentFixtureCircle < AgentFixtureShape: A circle.
  class: radius:
  inst: area name radius:
AgentFixtureReport < Object: Prints a canvas.
  inst: summaryOf:
AgentFixtureShape < Object: The abstract shape of the fixture domain.
  inst: area describe name
AgentFixtureSquare < AgentFixtureShape: A square.
  class: side:
  inst: area name side:

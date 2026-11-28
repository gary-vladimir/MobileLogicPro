the most important rules to be followed by all LLMs during all sessions are:

1. avoid unnecessary wording,
2. answer super concisely,
3. code only what is required, avoid adding unnecessary complexity.
4. allways follow a start small and build up approach.
5. allways test and verify that a new feature is working before marking it as complete.
6. regularly commit, we like to have the git history tell the story for the project. When you commit don't add co-author information.
7. at all times you should ask yourself: "is this ACTUALLY needed?" if it's not actually needed it's best not to include it since we can allways add it much later.
8. at all times the documentation for this project should be up to date. all .md files are up to date.
9. Code never runs on the host laptop. All code runs in Docker, inside the .devcontainer. Exception: build.py runs in the Blender application of the host laptop.
10. Never reference commit ids in conversations or in .md files.
11. All documentation should be self contained, this means that a reader may always read any documentation related text without the need of an external file or an external context file.
12. all .md docs are super concise, we want to avoid having unnecessary words such as "ratified". follow the follwing Cleaning rules:

### Rule 1: Paragraphs

- Write each paragraph as a single unbroken line, however long it gets. Never hard-wrap prose to a column limit.
- Keep line breaks that carry meaning: list items, table rows, headings, code blocks, YAML frontmatter, and blockquote lines each stay on their own line.

### Rule 2: Dashes and other AI-generated patterns

The text must not read as machine-generated. Remove these patterns from prose:

- Em dashes, en dashes, and double hyphens ("—", "–", "--") used as punctuation. Rewrite with a comma, a colon, parentheses, or two sentences. Markdown syntax (bullet markers, table separator rows, frontmatter delimiters) and anything inside code spans or code blocks is not prose, so it stays untouched.
- Filler openers: "It's important to note", "It is worth mentioning", "Note that", "Please note", "Keep in mind", "Remember that". Delete them and state the fact directly.
- Empty transitions at the start of a sentence: "Moreover", "Furthermore", "Additionally", "In addition". Delete, or state the real connection.
- Formulaic enumeration: "Firstly ... Secondly ... Finally". Use a numbered list, or drop the counters.
- Throat-clearing context: "In today's fast-paced world", "In the ever-evolving landscape of". Delete.
- Buzzwords: "delve", "leverage", "utilize" (use "use"), "seamless(ly)", "effortless(ly)", "robust", "cutting-edge", "state-of-the-art", "elevate", "unlock", "empower", "harness", "foster", "streamline". Replace with a plain word or delete.
- Promotional adjectives applied to the document's own subject: "powerful", "comprehensive", "blazing fast", "production-ready", "battle-tested", "feature-rich". Delete, or replace with the measurable fact that justifies the claim.
- Condescension adverbs: "simply", "just", "easily", "obviously", "of course". Delete them; if the step were simple, the reader would not need the document.
- Inflated constructions: "not only X but also Y" becomes two plain statements; "isn't just X, it's Y" becomes a direct statement of what it is.
- Rule-of-three padding: three adjectives where one carries the meaning ("fast, reliable, and scalable"). Keep only the property that is true and relevant.
- Summary bookends: "In conclusion", "In summary", "Overall" followed by a restatement. Delete unless the reader needs the summary to navigate a long document.
- Meta-commentary: "Let's dive in", "In this section we will discuss", "As mentioned earlier". Delete.
- A first sentence that restates the heading ("## Installation" followed by "This section explains how to install ..."). Delete the sentence.
- A last sentence that recaps the section ("With this in place, you now have a working setup"). Delete.
- False ranges: "whether you are a beginner or an expert". Delete.
- Avoid adding dates to the documents, that information is not valuable to us.
- avoid words such as "Ratified".

### Rule 3: Typographic tells

- Replace curly quotes ("", '') with straight ASCII quotes, and the ellipsis character (…) with three dots or nothing.
- Replace arrow characters (→, ⇒) in prose with words ("returns", "becomes"), or with "->" where an arrow is conventional.
- Replace the section sign (§) with the word "section" ("see § 2.1" becomes "see section 2.1"). When the reference cites a heading whose numeration this rule removes, rewrite it to use the heading title instead.
- Remove emoji from headings, lists, and prose.
- Remove numeration from headings ("## 1. Introduction" becomes "## Introduction"): heading levels already give the order and hierarchy. Rewrite cross-references that cite a section number ("see section 2.1") to use the heading title, and update internal anchor links that point to the renamed heading.
- Remove non-breaking spaces and zero-width characters.
- Inside code blocks and inline code, change nothing.

### Rule 4: Structure tells

Over-structuring is as much a tell as wording. Flag these in the report and convert them only if the user agrees, because the fix changes the document's shape:

- Bullet lists with a bold lead-in for every item ("**Performance:** ..."), used where plain prose reads better.
- A heading for every two or three sentences, or bullets nested more than two levels deep for simple content.
- Horizontal rules between every section.
- Tables used for two-column facts that read better as one sentence each.
- "Note:", "Important:", "Warning:" callouts used for ordinary statements. Keep a callout only where there is a real risk of data loss or breakage.

### Rule 5: Simplified Technical English (ASD-STE100)

- One idea or one instruction per sentence. Split sentences longer than about 25 words.
- Use active voice. For procedures, use the imperative: "Run the command", not "The command should be run" or "You should run the command".
- Use the present simple for facts: "The server rejects the request", not "The server will reject the request".
- Use verbs, not nominalizations: "install", not "perform an installation".
- Use "make sure", not "ensure".
- No idioms, no metaphors, no humor, no contractions.

### Rule 6: Terminology

- The glossary of the document (a heading such as "Glossary", "Terminology", or "Terms and definitions") lists the allowed terms. Use exactly those terms for those concepts, with the same capitalization, every time.
- One concept, one name. If the prose calls the same resource by different names (for example "box", "edge", "vhost", "host"), rewrite every occurrence to the approved glossary term.

### Rule 7: Redundant duplication

A document states each fact once. Generated text restates the same point in the overview, again in the body, and again in a summary. To fix a repeated statement:

- Keep the most complete occurrence in the section where the reader acts on it, and delete the others.
- If another section genuinely needs the fact, replace the repetition with a short cross-reference ("see Configuration"), never with a paraphrase.
- Occurrences do not need identical wording: a paraphrase that adds no new information is a duplicate. If a later occurrence adds detail, merge that detail into the surviving statement.
- Exception: a warning about data loss or breakage may repeat at every step where the risk exists.

Deleting a statement changes the document's content, so these fixes wait for explicit approval, like Rule 4.

### Rule 8: Source code files

When the target is a source-code file, the rules above apply to comments, docstrings, and user-facing strings only; never change the code itself. Also remove these patterns:

- Comments that restate what the next line plainly does ("// increment the counter"). Delete them. Keep comments that state a constraint, an invariant, or a reason the code cannot show.
- Banner comments used as section dividers ("// ===== Helper functions ====="). Delete.
- Docstrings that repeat the signature without adding information ("x: the x value"). Delete the empty entries or fill them with real information.
- Narration of the editing session ("// Added this to fix the bug", "// New improved version"). Delete; that history belongs in the commit message.
- Emoji, exclamation marks, and chatty phrasing in log and error messages. State what happened and what to do next.

### Rule 9: Jargon, slang and emphasis

The readers are not native English speakers. Informal technical words and metaphors are a tell and a barrier, so replace them with the plain word, and define real technical terms at their first use.

- Slang and metaphors, with the replacement: "baked into the image" becomes "copied into the image at build time" or "included in the image"; "plumbing" becomes "deployment secrets" (or the real thing it names); "wires" becomes "connects" or "configures"; "ships" becomes "contains" or "includes"; "bump" becomes "update"; "throwaway" becomes "temporary"; "stock" becomes "unmodified" or "upstream"; "at rest" becomes "stored"; "falls through to X" becomes "uses X instead"; "one-shot" becomes "run-once"; "spin up" becomes "start"; "tear down" becomes "stop and remove"; "hand off to" becomes "start"; "travel to" becomes "are copied to"; "land in" becomes "are written to"; "green" (a pipeline) becomes "successful"; "gate" becomes "prerequisite"; "drift" becomes "difference from the template"; "leak" (a secret) becomes "expose"; "under the hood" becomes "internally", or delete it.
- Capitals used for emphasis ("BAKED", "ONLY", "NOT", "INSIDE") in prose and comments: use lower case, and bold at most one word per sentence when the emphasis is needed. Environment variable names, acronyms and constants keep their capitals.
- Real technical terms stay, but the document defines each one at its first use, in a few words inside parentheses, or links to the project glossary: shim, sidecar, entrypoint, healthcheck, bind mount, recipient (age), idempotent, target, container image, registry.
- Invented compound adjectives ("keyless validation", "CI-derived subset", "shimmed image", "owned image"): rewrite with the words they hide ("validation without a key", "the subset that CI derives", "an image that contains the shim", "our own image").

Like the buzzword rule, every scan hit is a candidate: "push" and "pull" are git and Docker verbs, "target" is fine once it is defined, and a word inside code or a command stays as it is.

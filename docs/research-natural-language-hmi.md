# Natural-language interface over thesis, papers and daily notes: research notes

Researched 2026-11-28. Sources are product docs and papers; where I found nothing primary, it says so.

## What this means for TyLog

1. Answer only from retrieved passages and attach a clickable passage-level citation (note id + heading/page + quote) to every claim; if retrieval is empty, say "nothing found". This is the NotebookLM pattern and works with a 35B local model.
2. Retrieve with BM25 plus embeddings over section-sized chunks (Typst headings, PDF highlights as their own chunks), put at most ~5 chunks in the prompt, and run it on the Studio, with a smaller model on the Mac as fallback.
3. Every command that changes a note ("add this idea to 2.3") produces a proposed diff in the existing suggestion queue. Nothing is written until accept, and every accept is one undoable write. This extends the enrichment worker's suggest-only rule.
4. Voice: record, transcribe, then file the transcript as an inbox note with a ranked "route to" suggestion. Do not parse spoken commands live, and keep the language per-note instead of auto-detecting mid-sentence.
5. Evaluate before trusting: a small gold set of questions with known source passages, scored for citation precision/recall and faithfulness (RAGAS-style, judged by the Studio model). Keep thesis prose human-written; the assistant retrieves and proposes, it does not draft.

## 1. Source-grounded Q&A over your own corpus

NotebookLM answers from the selected sources; each citation shows the quoted passage on hover and scrolls the source viewer to that spot on click ([Google help](https://support.google.com/notebooklm/answer/14276569?hl=en)). One third-party guide notes it can still misread tables or overgeneralize, so the original stays the final check ([freeacademy.ai](https://freeacademy.ai/lessons/notebooklm-grounded-qa-citations)). A research-library guide says the citations point at a passage and carry no bibliographic metadata such as DOI or page number ([CASRAI](https://www.casrai.org/guides/notebooklm-for-research-workflows)). I could not confirm NotebookLM's training-data policy from the fetched pages. It is cloud-only regardless.

Elicit works on full text only when the paper is open access or you have access; otherwise it falls back to title and abstract ([Elicit support](https://support.elicit.com/en/articles/553025)). I found no primary description of how Elicit picks supporting quotes; sources are thin here. Elicit is cloud-only.

Obsidian Smart Connections ships a local embedding model, is "private and offline by default", and works on mobile. Its README does not describe chat citations ([repo](https://github.com/brianpetro/obsidian-smart-connections)). Its Lookup warns that a note containing the exact query text may not rank, which is the pure-embedding failure that hybrid search fixes. Reor chunks and embeds each note into a local LanceDB store and runs RAG Q&A through Ollama, but the repository was archived in March 2026 ([repo](https://github.com/reorproject/reor)). Khoj is self-hostable, takes local or online LLMs, and indexes PDF, Markdown and org-mode; the README names no chunking or embedding details ([repo](https://github.com/khoj-ai/khoj)). I did not find primary docs for Zotero AI plugins or Obsidian Copilot, so those are not covered.

Takeaway: only NotebookLM shows verifiable passage citations. The local tools mostly stop at "related notes", which leaves a gap TyLog can fill.

## 2. Natural-language commands that change notes

The evidence base is thin and mostly from adjacent domains. Horvitz's mixed-initiative principles say automated actions under uncertainty carry context-dependent costs, and that an uncertain system should ask via an efficient dialog, weighing the cost of bothering the user ([Horvitz, CHI '99](https://erichorvitz.com/uiact.htm)). A study of GitHub bots found developers prefer bots that are friendly but have limited autonomy, with more experienced developers accepting more autonomy, and recommends configurable autonomy ([Ghorbani et al., ICSE 2023](https://arxiv.org/abs/2302.05048)). That supports suggest-only by default with an opt-in "auto-accept" per command type later.

Products converge on propose-then-accept. Cursor's docs describe a review bar with accept or reject per file or per line ([Cursor docs](https://docs.cursor.com/agent/review)). Users complain loudly in forum threads when edits apply without a diff ([Cursor forum](https://forum.cursor.com/t/regression-ai-edits-applying-automatically-without-diff-approval-ui/154887)); these are user reports, not controlled evidence. Notion's API exposes suggested edits that are accepted or discarded ([Notion developers](https://developers.notion.com/guides/mcp/tools-comments)). VS Code and Visual Studio Copilot Edits offer per-chunk accept/reject and revert ([VS Code docs](https://code.visualstudio.com/docs/copilot/chat/review-code-edits)).

I found no controlled study comparing confirmation dialogs with direct manipulation for AI note edits. Treat the recommendation as design reasoning, not measured fact. Concretely: show the diff in place (the target section with the inserted line highlighted), one tap to accept, and a visible undo.

## 3. Voice capture to structured notes on mobile

I found no primary study or product doc on push-to-talk versus wake word versus post-hoc routing for note apps, so the pattern recommendation above is design judgment. What is documented is the ASR risk. Whisper is trained on 680,000 hours of multilingual, multitask data ([Radford et al.](https://arxiv.org/abs/2212.04356)). On code-switched speech, a 2026 paper reports Whisper language confusion, with word error rate rising from 0.16 to 0.26 on SwitchLingua and from 0.15 to 0.54 on Spliced FLEURS ([arXiv 2610.11275](https://arxiv.org/pdf/2610.11275)). Another reports Whisper can fail to produce code-switched words and can translate instead of transcribe even when told to transcribe ([Casablanca, arXiv 2410.04527](https://arxiv.org/pdf/2410.04527)). I only saw search snippets of both, not the full papers.

Implication for ru/en/pt: keep note-level language, do not trust a spoken command grammar, and route from the transcript text. That makes routing a text-classification problem you can test.

## 4. Retrieval design for small local models

BM25 remains a strong zero-shot baseline; dense retrievers often trail it out of domain ([BEIR](https://arxiv.org/abs/2104.08663)). Anthropic reports that adding BM25 to embeddings improves top-20 retrieval failure, and that prepending chunk context plus BM25 cut failures from 5.7% to 2.9%, to 1.9% with reranking ([Anthropic](https://www.anthropic.com/news/contextual-retrieval)). That is a vendor blog on its own benchmark, not independent. The cheap version for TyLog: prefix each chunk with "thesis > 2.3 > heading" or "paper title > highlight p.4" before embedding and indexing.

Context position matters. Accuracy drops when the relevant passage sits in the middle of a long input ([Liu et al.](https://arxiv.org/abs/2307.03172)), so fewer, better-ranked chunks beat filling the context window.

Citation granularity: ALCE finds that even the best models lack complete citation support about half the time on ELI5, and its automatic metrics correlate with human judgment ([Gao et al.](https://arxiv.org/abs/2305.14627)). So cite at passage level, and verify afterwards that the cited chunk actually supports each sentence (a second pass by the Studio model). RAGAS defines reference-free metrics for retrieval quality, faithful use of context, and generation quality ([Es et al.](https://arxiv.org/abs/2309.15217)). I did not see the individual metric definitions on the abstract page, so read the paper before implementing.

## 5. LLM interfaces for academic reading and writing

The Semantic Reader project built ten prototype reading interfaces, reports usability studies with more than 300 participants, and frames the work as discovery, efficiency, comprehension, synthesis and accessibility ([Lo et al.](https://arxiv.org/abs/2303.14334)). Paper Plain (key-question index, plain-language section summaries) made papers easier to read without loss of comprehension in a usability study, and participants valued the key-question index most ([August et al.](https://arxiv.org/abs/2203.00130)). That fits a thesis reader too: guide people to the answering passage, not to a generated answer. CiteSee personalized citation cues from the reader's own reading history and beat three baselines for discovery in a lab study ([Chang et al., CHI 2023](https://arxiv.org/pdf/2302.07302)). That supports using your own highlights and notes as the signal.

What hurt: in a 1,506-person experiment, an opinionated writing assistant shifted both what participants wrote and the views they reported afterwards, which the authors call latent persuasion ([Jakesch et al., CHI 2023](https://arxiv.org/pdf/2302.00560)). That is the closest primary evidence I found for losing your own voice, and it comes from a generic opinion task, not thesis writing. I did not find a primary study on over-reliance in academic writing specifically; sources are thin. The mitigation is design: the assistant retrieves your own words and cited sources, and does not suggest claims.

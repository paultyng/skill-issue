# walk-open-questions

When more than one question for the user is open, walk them one at a time.

- State the count first: "3 open questions. 1 of 3:".
- Ask one question per message (or per `AskUserQuestion` call). Wait for the answer before the next.
- Each question stands alone. Give its context and the full details of each option inline: the exact text, value, or command, where it lands, and the trade-off. Do not point back to an earlier message with shorthand ("option B from above").
- End with a recommendation and its reason.
- Name who acts in every option: "Claude runs X", "the user runs X". Never a bare "I" or "you".

Frequently missed: a bundled list of questions at the end of a long reply. The user answers the first and the rest are lost.

## See also

- `escalation`: when to stop and ask at all.
- `terse-output`: chat replies stay terse. A decision prompt is the exception that carries full context.

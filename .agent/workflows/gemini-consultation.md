---
description: Gemini-Assisted Implementation Workflow (Consultation & Verification Loop)
---

This workflow defines the iterative process for adding new features or making complex logic changes using Gemini AI as a peer reviewer.

### Phase 1: Pre-Implementation Consultation
1. **Explain the Goal**: Navigate to the provided Gemini URL (https://gemini.google.com/app?hl=ar&pli=1).
2. **Describe the Proposed Solution**: Explain exactly "what" you will add and "how" (code architecture, logic, dependencies).
3. **Capture Advice**: Synthesize Gemini's response to identify legal gaps, technical edge cases, or architecture improvements.

### Phase 2: Implementation
1. **Apply Findings**: Write the code incorporating Gemini's recommendations.
2. **Self-Review**: Ensure the implementation matches the plan discussed.

### Phase 3: Post-Implementation Verification
1. **Show the Result**: Return to Gemini and paste the actual implemented code/logic.
2. **Ask for Critique**: Specifically ask: "I implemented this using [method]. Is it correct? Is anything missing? Are there any hidden bugs?"
3. **Iterate**: If Gemini identifies gaps, implement the fixes and return to Gemini for a final "stamp of approval".
4. **Finalize**: Only mark the task as complete once Gemini confirms the implementation is "Correct".

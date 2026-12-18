# Agent handoff

Read [the field procedure](docs/Guide.md) before acting. Work only on the requested machine. Keep the working VM, its backing chain and its existing boot files intact.

1. Record host OS and kernel, GPU, Reims commit, guest version and architecture. Test the unmodified current upstream path first. If it works, report that and stop. If the host has no working hardware H.264 encoder, diagnose that first.
2. Use this fallback only in a separate matching 9260837 environment. Never downgrade an active installation to fit these instructions. Check the three hashes and run the standalone test before proposing a boot change.
3. Get the owner's approval for shutdown and deployment. Require a tested rollback set. Prepare a candidate from a trusted offline copy. No writes to live or original media. Never disable platform security or change firmware order.
4. Run the independent client and decode all three synthetic streams. Test application control only on user-approved disposable content. Never send prompts, access accounts or capture personal content without permission.
5. Return versions, the selected encoder, pass counts, any failure code, the exact local rollback paths and whether the original VM is untouched. Separate this run's evidence from the historical results. Do not upload images, logs, recordings, local paths, identifiers or secrets to an issue.

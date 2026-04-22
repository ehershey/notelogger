// notelogger.js
// Usage: osascript -l JavaScript notelogger.js "My Note Title" "Did a thing" "named blahblah" [ "10:00" ]

// Open a note and log text under a heading for the current date.
// Add the heading directly under the title if it's not already there.


function run(argv) {
  const noteTitle = argv[0];
  if (!noteTitle) {
    console.log("Usage: osascript -l JavaScript notelogger.js \"My Note Title\" \"Did a thing\" \"named blahblah\" [ \"10:00\" ]");
    return;
  }

  const d = new Date();
  const dateStamp = [
    d.getFullYear(),
      String(d.getMonth() + 1).padStart(2, "0"),
        String(d.getDate()).padStart(2, "0"),
        ].join("-");
  const Notes = Application("Notes");
  Notes.includeStandardAdditions = true;

  // Find the note
  const matches = Notes.notes.whose({ name: noteTitle });
  if (matches.length === 0) {
    console.log(`Note not found: "${noteTitle}"`);
    return;
  }

  const note = matches[0];
  const body = note.body(); // plain text content

  console.log(`Note found: "${note.name()}"`);

  if (body.includes(dateStamp)) {
    console.log(`Date "${dateStamp}" already present.`);
    return;
  }

  console.log(`Date "${dateStamp}" not found — inserting after title...`);

  // Notes stores content as HTML internally.
  // We inject the stamp as the first line after the title paragraph.
  const currentHtml = note.body();

  // The title is always the first <div> or <p> block.
  // Insert a new line with the date stamp right after the first closing block tag.
  const insertAfter = /(<\/(?:div|p|h1|h2|h3)>)/i;
  const newHtml = currentHtml.replace(insertAfter, `$1<div>${dateStamp}</div>`);

  if (newHtml === currentHtml) {
    // Fallback: couldn't find a block tag, just prepend before all content
    note.body = `<div>${dateStamp}</div>` + currentHtml;
  } else {
    note.body = newHtml;
  }

  console.log("Done — date stamp inserted.");
}

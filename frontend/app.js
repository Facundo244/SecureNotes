
const form = document.getElementById("note-form");
const input = document.getElementById("note");
const notes = document.getElementById("notes");
const status = document.getElementById("status");

async function loadNotes() {
    try {
        const response = await fetch("/api/notes");

        if (!response.ok) {
            throw new Error("API unavailable");
        }

        const data = await response.json();

        notes.replaceChildren();

        for (const note of data) {
            const item = document.createElement("li");
            item.textContent = note.content;
            notes.appendChild(item);
        }
    } catch {
        status.textContent = "No se pudo conectar con la API.";
    }
}

form.addEventListener("submit", async (event) => {
    event.preventDefault();

    const content = input.value.trim();

    if (!content || content.length > 500) {
        return;
    }

    try {
        const response = await fetch("/api/notes", {
            method: "POST",
            headers: {
                "Content-Type": "application/json"
            },
            body: JSON.stringify({ content })
        });

        if (!response.ok) {
            throw new Error("Request failed");
        }

        input.value = "";
        status.textContent = "Nota guardada correctamente.";

        await loadNotes();
    } catch {
        status.textContent = "Error al guardar la nota.";
    }
});

loadNotes();

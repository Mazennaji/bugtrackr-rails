document.addEventListener("DOMContentLoaded", () => {
  const csrfToken = document.querySelector('meta[name="csrf-token"]')?.getAttribute("content");
  let draggedCard = null;
  let sourceCol = null;

  const updateCount = (col) => {
    const countEl = col?.querySelector(".col-count");
    const cardsEl = col?.querySelector(".col-cards");
    if (countEl && cardsEl) countEl.textContent = cardsEl.querySelectorAll(".issue-card").length;
  };

  document.querySelectorAll(".issue-card[draggable='true']").forEach((card) => {
    card.addEventListener("dragstart", (e) => {
      draggedCard = card;
      sourceCol = card.closest(".kanban-col");
      card.classList.add("dragging");
      e.dataTransfer.effectAllowed = "move";
      e.dataTransfer.setData("text/plain", card.dataset.issueId);
    });

    card.addEventListener("dragend", () => {
      card.classList.remove("dragging");
      document.querySelectorAll(".kanban-col.drag-over").forEach((c) => c.classList.remove("drag-over"));
      draggedCard = null;
      sourceCol = null;
    });
  });

  document.querySelectorAll(".kanban-col[data-column-id]").forEach((col) => {
    col.addEventListener("dragover", (e) => {
      if (!draggedCard) return;
      e.preventDefault();
      e.dataTransfer.dropEffect = "move";
      col.classList.add("drag-over");
    });

    col.addEventListener("dragleave", (e) => {
      if (!col.contains(e.relatedTarget)) col.classList.remove("drag-over");
    });

    col.addEventListener("drop", async (e) => {
      e.preventDefault();
      col.classList.remove("drag-over");
      if (!draggedCard || col === sourceCol) return;

      const card = draggedCard;
      const fromCol = sourceCol;
      const targetCards = col.querySelector(".col-cards");
      const targetColumnId = col.dataset.columnId;
      const moveUrl = card.dataset.moveUrl;

      targetCards.appendChild(card);
      updateCount(fromCol);
      updateCount(col);

      try {
        const res = await fetch(moveUrl, {
          method: "PATCH",
          headers: {
            "Content-Type": "application/json",
            "Accept": "application/json",
            "X-CSRF-Token": csrfToken || ""
          },
          body: JSON.stringify({ column_id: targetColumnId })
        });
        if (!res.ok) throw new Error("Move failed");
      } catch (_err) {
        fromCol.querySelector(".col-cards").appendChild(card);
        updateCount(fromCol);
        updateCount(col);
      }
    });
  });
});

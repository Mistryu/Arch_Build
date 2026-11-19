// The "/ search" line shared by the cheat sheet's key pages (KeySearch.qml)
// and its Packages tab (PackagesView.qml): one filter, one way of typing.
.pragma library

// Does `query` match? Not case-sensitive; every word of the query must be
// found somewhere in `fields` (a list of texts), so "move group" finds
// "Move window into group left".
function matches(query, fields) {
    const words = query.toLowerCase().split(/\s+/).filter(w => w)
    if (!words.length) return true
    const hay = fields.filter(f => f).join("\n").toLowerCase()
    return words.every(w => hay.includes(w))
}

// A key typed into the search line: returns the new query, or null when the
// key is not text (the caller handles Enter, Esc, arrows itself).
function typed(query, event) {
    if (event.key === Qt.Key_Backspace) return query.slice(0, -1)
    if (event.text && event.text.length === 1 && event.text >= " " && event.key !== Qt.Key_Delete)
        return query + event.text
    return null
}

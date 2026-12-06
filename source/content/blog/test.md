---
template: default.html
title: cool title
person: me
hobbies:
  - photo
  - vfx
---

# A Markdown doc
just a demo document

<%= page.person %>
<% for i, item in pairs(page.hobbies) do %>
 * <%= item -%>
<% end %>

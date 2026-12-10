---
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

<% if page.prev then %>
  <%= page.prev.url %>
<% end %>

<% if page.next then %>
  <%= page.next.url %>
<% end %>

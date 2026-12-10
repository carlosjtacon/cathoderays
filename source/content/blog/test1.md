---
title: cool title
date: 2026-05-09
person: me
hobbies:
  - photo
  - vfx
---

# A Markdown doc
just a demo document
<%= page.date %>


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

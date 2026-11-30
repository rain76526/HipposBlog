---
layout: page
title: 程式 Code
permalink: /code
---

{% assign code_posts = site.posts | where_exp: "post", "post.categories contains 'code'" %}
{% for post in code_posts %}
  <div class="post-preview">
    <a href="{{ post.url | prepend: site.baseurl }}">
      <h2>{{ post.title }}</h2>
    </a>
    <p>{{ post.excerpt | strip_html | truncatewords: 30 }}</p>
    <small>{{ post.date | date: "%Y/%m/%d" }}</small>
  </div>
  <hr>
{% endfor %}

---
layout: page
title: 旅遊 Travel
permalink: /travel
---

{% assign travel_posts = site.posts | where_exp: "post", "post.categories contains 'travel'" %}
{% for post in travel_posts %}
  <div class="post-preview">
    <a href="{{ post.url | prepend: site.baseurl }}">
      <h2>{{ post.title }}</h2>
    </a>
    <p>{{ post.excerpt | strip_html | truncatewords: 30 }}</p>
    <small>{{ post.date | date: "%Y/%m/%d" }}</small>
  </div>
  <hr>
{% endfor %}

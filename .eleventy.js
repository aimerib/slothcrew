import { existsSync } from "node:fs";
import syntaxHighlight from "@11ty/eleventy-plugin-syntaxhighlight";
import EleventyVitePlugin from "@11ty/eleventy-plugin-vite";
import wasm from 'vite-plugin-wasm';
import topLevelAwait from "vite-plugin-top-level-await";

export default function(eleventyConfig) {
  eleventyConfig.addPlugin(syntaxHighlight);

  eleventyConfig.addPlugin(EleventyVitePlugin, {
		tempFolderName: '.11ty-vite',

		viteOptions: {
			publicDir: 'public',
      plugins: [wasm(), topLevelAwait()],
			clearScreen: false,
      server: {
				mode: 'development',
				middlewareMode: true,
			},
			appType: 'custom',
			assetsInclude: ['**/*.xml', '**/*.txt'],
			build: {
				mode: 'production',
				sourcemap: 'true',
				manifest: true
			}
		}
	})
  eleventyConfig.addPassthroughCopy("assets");
  eleventyConfig.addPassthroughCopy("images");
  // Vite copies its publicDir (public/ inside the Eleventy output) to the site
  // root as-is. Files that no page references must go through it, or the Vite
  // build drops them.
  eleventyConfig.addPassthroughCopy({ "robots.txt": "public/robots.txt" });
  eleventyConfig.addPassthroughCopy({ "images/slowly-by-lantern.jpg": "public/social/slowly-by-lantern.jpg" });
  eleventyConfig.addPassthroughCopy({ "images/the-door-in-the-dark.jpg": "public/social/the-door-in-the-dark.jpg" });
  eleventyConfig.addPassthroughCopy({ "resume/aimeri-baddouh-resume.pdf": "public/resume/aimeri-baddouh-resume.pdf" });
  eleventyConfig.addPassthroughCopy({"game/": "assets/js/"});

  // Vite leaves an address it cannot find as it is, so a picture that was never made
  // would go out as a dead link.
  eleventyConfig.on("eleventy.after", ({ results, runMode }) => {
    if (runMode !== "build") return;
    const addresses = results.flatMap(({ content }) => String(content ?? "").match(/\/assets\/images\/[\w./-]+\.\w+/g) ?? []);
    const gone = new Set(addresses.filter(address => !existsSync("." + address)));
    if (gone.size) throw new Error(`Listed, but not there:\n${[...gone].join("\n")}`);
  });

  // A post whose first line repeats its title shows the title once.
  eleventyConfig.addFilter("withoutTitle", (content, title) => {
    const plain = text => text.replace(/<[^>]+>|&[a-z0-9#]+;|[^\p{L}\p{N}]+/giu, "").toLowerCase();
    return content.replace(/^\s*<h1[^>]*>(.*?)<\/h1>\s*/s, (all, heading) => plain(heading) === plain(title) ? "" : all);
  });

  eleventyConfig.setServerOptions({
    showAllHosts: true,
    port: 8081,
    encoding: "utf-8",
    extensions: {
      js: "text/javascript",
      mjs: "text/javascript",
      json: "application/json"
    }
  });
  
  eleventyConfig.addCollection("posts", function(collectionApi) {
    return collectionApi.getFilteredByGlob("blog/posts/*.md").sort((a, b) => {
      return new Date(b.date) - new Date(a.date);
    });
  });
  
  eleventyConfig.addCollection("tagList", function(collectionApi) {
    const tagSet = new Set();
    collectionApi.getAll().forEach(item => {
      if ("tags" in item.data) {
        let tags = item.data.tags;
        if (typeof tags === "string") {
          tags = [tags];
        }
        tags.filter(tag => tag !== "posts").forEach(tag => tagSet.add(tag));
      }
    });
    return [...tagSet].sort();
  });
  
  // Printer's quotes. The titles are set in an old typeface whose straight
  // quotes look like closing ones, so titles and descriptions need it too.
  eleventyConfig.amendLibrary("md", md => md.set({ typographer: true }).disable("replacements"));
  eleventyConfig.addFilter("typeset", text => String(text ?? "")
    .replace(/(^|[\s(\[{\u2013\u2014-])"/g, "$1\u201c").replace(/"/g, "\u201d")
    .replace(/(^|[\s(\[{\u2013\u2014\u201c-])'/g, "$1\u2018").replace(/'/g, "\u2019")
    .replace(/ - /g, "\u00a0\u2013 "));

  // Tags are lower case in the posts; these are the names people know them by.
  const topics = {
    "ai": "AI",
    "ai strategy": "AI strategy",
    "local ai": "local AI",
    "llm": "LLMs",
    "rust": "Rust",
    "webassembly": "WebAssembly",
    "crossplatform": "cross-platform code",
    "game engine": "game engines",
    "text adventure": "text adventures",
  };
  eleventyConfig.addFilter("topic", tag => topics[tag] ?? tag);

  eleventyConfig.addShortcode("year", () => String(new Date().getFullYear()));

  eleventyConfig.addFilter("formatDate", function(dateObj) {
    if (typeof dateObj === 'string') {
      dateObj = new Date(dateObj);
    }
    
    const options = { year: 'numeric', month: 'long', day: 'numeric', timeZone: 'UTC' };
    return dateObj.toLocaleDateString('en-US', options);
  });

  eleventyConfig.addCollection("sitemapPages", function(collectionApi) {
    return collectionApi.getAll().filter(item => {
      const excludedPaths = ['404.html'];
      return !excludedPaths.some(path => item.url.includes(path));
    });
  });

  eleventyConfig.setTemplateFormats([
    "md", 
    "html",
    "njk",
    "css",
    "js",
    "xml",
    "wasm"
  ]);

  eleventyConfig.ignores.add("**/README.md");
  // Other checkouts of this site (git worktrees) and the picture studio are not pages.
  eleventyConfig.ignores.add(".claude/**");
  eleventyConfig.ignores.add("studio/**");
  eleventyConfig.watchIgnores.add("studio/**");

  eleventyConfig.addFilter("getRelatedPosts", function(page, collection) {
    const currentPost = collection.posts.find(post => post.url === page.url);
    const tags = currentPost.data.tags;
    const currentPostUrl = currentPost.url;
    
    if (!tags) return [];

    const relatedPosts = collection.posts
      .filter(item => {
        if (item.url === currentPostUrl) return false;
        
        const itemTags = item.data.tags || [];
        return tags.some(tag => itemTags.includes(tag));
      })
      .sort((a, b) => {
        const aTags = a.data.tags || [];
        const bTags = b.data.tags || [];
        const aMatches = tags.filter(tag => aTags.includes(tag)).length;
        const bMatches = tags.filter(tag => bTags.includes(tag)).length;
        return bMatches - aMatches;
      })
      .slice(0, 3);

    return relatedPosts;
  });

  return {
    dir: {
      input: ".",
      output: "_site",
      includes: "blog/_includes",
      layouts: "blog/_layouts",
      data: "blog/_data"
    },
    htmlTemplateEngine: "njk",
    markdownTemplateEngine: "njk",
    passthroughFileCopy: true
  };
}; 
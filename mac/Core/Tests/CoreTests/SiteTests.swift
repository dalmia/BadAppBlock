import Testing

@testable import Core

@Suite struct SiteTests {
  @Test("a typed site becomes a bare lowercase hostname")
  func normalizesTypedSites() {
    #expect(Site.normalize("YouTube.com") == "youtube.com")
    #expect(Site.normalize("https://www.reddit.com/r/x") == "reddit.com")
    #expect(Site.normalize("  http://m.YouTube.com:443/watch?v=1  ") == "m.youtube.com")
    #expect(Site.normalize("youtube.com.") == "youtube.com")
    #expect(Site.normalize("news.ycombinator.com?x=1") == "news.ycombinator.com")
    #expect(Site.normalize("my-site.co.uk") == "my-site.co.uk")
  }

  @Test("text that is not a website is rejected")
  func rejectsNonSites() {
    for input in [
      "youtube", "", "   ", "a..com", ".com", "youtube.c", "youtube.c0m", "bad_site.com",
      "https://", "1.2.3.4",
    ] {
      #expect(Site.normalize(input) == nil, "\(input)")
    }
  }
}

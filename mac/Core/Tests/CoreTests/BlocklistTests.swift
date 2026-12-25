import Testing

@testable import Core

@Suite struct BlocklistTests {
  let list = Blocklist(blocks: [
    Block(name: "Video", sites: ["YouTube.com", "https://www.reddit.com/r/x"])
  ])

  @Test("hosts are the normalized sites of blocks that are on, deduped and sorted")
  func hostsAreNormalizedDedupedSorted() {
    let list = Blocklist(blocks: [
      Block(name: "A", sites: ["youtube.com", "Reddit.com", "not a site"]),
      Block(name: "B", sites: ["www.youtube.com"]),
      Block(name: "Off", sites: ["x.com"], isOn: false),
    ])
    #expect(list.hosts == ["reddit.com", "youtube.com"])
  }

  @Test("blocking youtube.com blocks youtube.com")
  func blocksExactSite() { #expect(list.isBlocked("youtube.com")) }

  @Test("blocking youtube.com also blocks m.youtube.com")
  func blocksSubdomains() { #expect(list.isBlocked("m.youtube.com")) }

  @Test("a host with capitals or a trailing dot is still blocked")
  func blocksUnusualSpelling() {
    #expect(list.isBlocked("WWW.YouTube.COM."))
  }

  @Test("look-alike sites are never blocked")
  func neverBlocksLookAlikes() {
    #expect(!list.isBlocked("notyoutube.com"))
    #expect(!list.isBlocked("youtube.com.evil.net"))
    #expect(!list.isBlocked("google.com"))
    #expect(!list.isBlocked(""))
  }

  @Test("a switched-off block blocks nothing")
  func offBlockBlocksNothing() {
    let list = Blocklist(blocks: [Block(name: "Video", sites: ["youtube.com"], isOn: false)])
    #expect(!list.isBlocked("youtube.com"))
  }

  @Test("Apple's own domains are never blocked, even when listed")
  func neverBlocksApple() {
    let apple = [
      "apple.com", "icloud.com", "icloud-content.com", "mzstatic.com", "cdn-apple.com",
      "apple-cloudkit.com", "aaplimg.com", "apple-dns.net",
    ]
    let list = Blocklist(blocks: [Block(name: "Apple", sites: apple)])
    for host in apple {
      #expect(!list.isBlocked(host), "\(host)")
      #expect(!list.isBlocked("sub." + host), "sub.\(host)")
    }
  }
}

@Test("the matching blocked site is named, so the blocked page can show it")
func matchNamesTheBlockedSite() {
  let list = Blocklist(blocks: [Block(name: "Food", sites: ["swiggy.com"])])
  #expect(list.match("www.swiggy.com") == "swiggy.com")
  #expect(list.match("swiggy.com") == "swiggy.com")
  #expect(list.match("notswiggy.com") == nil)
  #expect(list.match("www.apple.com") == nil)
}

//
//  xmlParsers.swift
//  Tagger
//
//  Created by Adam on 11/11/2026.
//
import Foundation

///XML parsing looking for s AND w elements ->> used for full XML parsing:: get s block, & w block ; text == s.text, w = word
/// The class has three parser functions differing by signature and operations based on start sent, in sentence or end of sent
/// These functions are slightly different from those in the SWParser class, >> guard conditions, s + w presence, and are kept separate for simplicity.
///NOTE for parser, delegate, class ::: `parser` functions below are overloaded : functs can have same basename IF full function signatures are different :: each function corresponds to a distinct lifecycle event that XMLParser needs to report to its delegate — names are required too - parser is the name of one of the 'behind the scenes' functions in the XMLParser I want the delegate to call

class SWParser: NSObject, XMLParserDelegate {
    var results: [HashableSentence] = []
    private var currentSID: String?
    private var currentTokens: [String] = []
    private var insideS = false
    private var insideW = false
    private var currentTokText: String = ""

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName: String?,
        attributes: [String: String]
    ) {
        switch elementName {
        case "s":
            insideS = true
            currentSID = attributes["id"]
            currentTokens = []
        case "w":
            guard insideS else { return }
            insideW = true
            currentTokText = ""   // w's own id (attributes["id"]) is available here if needed later
        default:
            break
        }
    }

    func parser(
        _ parser: XMLParser,
        foundCharacters string: String
    ) {
        guard insideW else { return }
        currentTokText += string
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName: String?
    ) {
        switch elementName {
            case "w":
                guard insideS, insideW else { return }
                currentTokens.append(currentTokText)
                insideW = false
            case "s":
                guard let id = currentSID else { return }
                print("have sent :: tokens == \(currentTokens.count)")
                results.append(HashableSentence(id: id, tokens: currentTokens, conllMetas: [], uuidList: []))
                insideS = false
            default:
                break
        }
    }
}

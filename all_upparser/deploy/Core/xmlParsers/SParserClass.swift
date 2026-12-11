//
//  xmlParsers.swift
//  Tagger
//
//  Created by Adam on 11/11/2026.
//
import Foundation

///XML parsing looking for s elements ->> used for XML-CONLL parsing:: get s block, text == s.text
/// The class has three parser functions differing by signature and operations based on start sent, in sentence or end of sent
/// These functions are slightly different from those in the SWParser class, as they differ by guard conditions, s + w presence, and are kept separate for simplicity.
///NOTE for parser, delegate, class ::: `parser` functions below are overloaded : functs can have same basename IF full function signatures are different :: each function  corresponds to a distinct lifecycle event that XMLParser needs to report to its delegate — names are required too - parser is the name of one of the 'behind the scenes' functions in the XMLParser I want the delegate to call
class SParser: NSObject, XMLParserDelegate {
    var results: [XMLConllElement] = []
    private var currentID: String?
    private var currentText: String = ""
    private var insideS = false

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName: String?,
        attributes: [String: String]
    ) {
        if elementName == "s" {
            insideS = true
            currentID = attributes["id"]
            currentText = ""
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if insideS { currentText += string }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String,
                namespaceURI: String?, qualifiedName: String?) {
        if elementName == "s", let id = currentID {
            let fullBlob = "# sent_id = \(id)\n" + currentText
            results.append(XMLConllElement(id: id, blob: fullBlob))
            insideS = false
        }
    }
}

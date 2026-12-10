//
//  CollectionExtensions.swift
//  Tagger
//
//  Created by Adam on 10/12/2026.
//
import Foundation

/// use collection as need to get .Count
extension Collection where Element == TempToken {
    
    func makeHashableSentFromTestToks()-> HashableSentence?{
        guard self.count > 0 else {return nil}
        var keepTokens: [String] = []
        for item in self {
            if item.form != ""{
                keepTokens.append(item.form)
            }
        }
        let returnObject = HashableSentence(id: UUID().uuidString, tokens: keepTokens, conllMetas: [], uuidList: [])
        for x in returnObject.tokens{
            print(x)
        }
        return returnObject
    }
}


extension Collection where Element == TempToken {
    func toHashableSent() -> HashableSentence? {
        guard !isEmpty else {return nil }
        return Array(self).makeHashableSentFromTestToks()
    }
    
    func toShowString()-> AttributedString {
        guard !isEmpty else {return "error1" }
        if let hashableSent = self.makeHashableSentFromTestToks(){
            return hashableSent.markupTokenisationInSent() // 
        } else { return "error2" }
    }
}

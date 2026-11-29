//
//  XmlHeaderAttribs.swift
//  Tagger
//
//  Created by Adam on 29/11/2026.
//


struct XmlHeaderAttribs: Codable {
    // get lengths for sequences, subtokens, defaulting to 1 and, for latter, -99 if CNN-BiLSTM, -1 if error, or, if supplied value, this value
    var xmlTitle: String
    var xmlAuthorName: String
    var lang: String
    var treebank: String
    var taggingDate: String
    var sourceFile: String
    var runID: String
    var maxPipelineStep: String
    var modelArchitecture: String
    var runRetokeniser: String
    var tokenizingMethod: String
    var sentencizingMethod: String
    var maxWords: String
    var maxSeqLen: String
    var exitCondition: String
    var interruptRequested: String
    init(
        xmlTitle: String? = nil,
        xmlAuthorName: String? = nil,
        lang: String? = nil,
        treebank: String? = nil,
        taggingDate: String? = nil,
        sourceFile: String? = nil,
        runID: String? = nil,
        maxPipelineStep: String? = nil,
        modelArchitecture: ModelArchitecture? = nil,
        runRetokeniser: String? = nil,
        tokenizingMethod: String? = nil,
        sentencizingMethod: String? = nil,
        maxWords: String? = nil,
        maxSeqLen: String? = nil,
        exitCondition: String? = nil,
        interruptRequested: String? = nil
    ) {
        self.xmlTitle = xmlTitle ?? "xmlTitle"
        self.xmlAuthorName = xmlAuthorName ?? "xmlAuthorName"
        self.lang = lang ?? "lang"
        self.treebank = treebank ?? "treebank"
        self.taggingDate = taggingDate ?? "taggingDate"
        self.sourceFile = sourceFile ?? "sourceFile"
        self.runID = runID ?? "runID"
        self.maxPipelineStep = maxPipelineStep ?? "maxPipelineStep"
        self.modelArchitecture = modelArchitecture?.rawValue ?? "modelArchitecture"
        self.runRetokeniser = runRetokeniser ?? "runRetokeniser"
        self.tokenizingMethod = tokenizingMethod ?? "tokenizingMethod"
        self.sentencizingMethod = sentencizingMethod ?? "sentencizingMethod"
        self.maxWords = maxWords ?? "0"
        self.maxSeqLen = modelArchitecture?.rawValue == "distilbert" ? maxSeqLen ?? "ERR" : "NA"
        self.exitCondition = "exitCondition"
        self.interruptRequested = "false"
    }
}
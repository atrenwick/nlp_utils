//
//  CustomPickerHelper.swift
//  Tagger
//
//  Created by Adam on 01/12/2026.
//


protocol CustomPickerHelper {
    var model: AppModel { get }
}
extension CustomPickerHelper{
    // which treebanks are compatibl with this architecture + lang combinaiton
    var availableTreebanks: [Language.Treebank] {
        ConfigurationRules.availableTreebanks(
            for: model.myConfig.parsingConfig.modelArchitecture,
            language: model.myConfig.parsingConfig.selectedLanguage
        )
    }
    // which languages are compatible with this architecture
    var availableLanguages: [Language] {
        ConfigurationRules.availableLanguages(for: model.myConfig.parsingConfig.modelArchitecture)
            .sorted {$0.rawValue < $1.rawValue}
    }
    
    // is the selected treebank one of the available treebanks
    var isSelectedTBavailable: Bool {
        !model.myConfig.parsingConfig.selectedLanguage.availableTBs.contains(model.myConfig.parsingConfig.selectedTreebank)
    }
    // is the selected architecture one of the available architectures
    var isSelectedArchValid: Bool {
        !model.myConfig.parsingConfig.selectedLanguage.availableArchs.contains(model.myConfig.parsingConfig.modelArchitecture)
    }
    // is the selected treebank valid for this language
    var isSelectedTBvalid: Bool {
        !model.myConfig.parsingConfig.selectedLanguage.availableTBs.contains(model.myConfig.parsingConfig.selectedTreebank)
    }
    // safely upate TB
    func updateSelectedTB() {
        if isSelectedTBavailable, let first = model.myConfig.parsingConfig.selectedLanguage.availableTBs.first {
            model.myConfig.parsingConfig.selectedTreebank = first
        }
    }
    // safely update TB and language
    func updateLangAndTB(){
        if isSelectedArchValid || isSelectedTBvalid {
            if let first = availableLanguages.first {
                model.myConfig.parsingConfig.selectedLanguage = first
                if let firstTB = model.myConfig.parsingConfig.selectedLanguage.availableTBs.first {
                    model.myConfig.parsingConfig.selectedTreebank = firstTB
                }
            }
        }
    }
    // safely update selected treebank without checking if TB is available
    func updateSelectedModel(){
        if let first = model.myConfig.parsingConfig.selectedLanguage.availableTBs.first {
            model.myConfig.parsingConfig.selectedTreebank = first
        }
    }
    // update selected language
    func updateSelectedLanguage(){
        if model.myConfig.inputConfig.detectLanguage {
            if let detectedLang = TaggerConfig.InputConfig.FileIngestionWorkflow.detectLangInFilename(inputURL:model.myConfig.inputConfig.selectedInputFile){
                model.myConfig.parsingConfig.selectedLanguage = detectedLang
            }
        }
    }
    
}

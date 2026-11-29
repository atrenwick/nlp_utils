//
//  ExtensionsTemp.swift
//  Tagger
//
//  Created by Adam on 28/11/2026.
//

//import Foundation
/*
 AdditionalExportButtonView
 func coordinateAdditionalExports(run: RunOutput, additionalExportFormat: ExportFormat,processingStatus: ProcessingStatus)
 
 func additionalExportRunner(
     run: RunOutput,
     additionalExportFormat: ExportFormat,
     processingStatus: ProcessingStatus
 ) throws -> RunOutput
 
 
 
 func processAdditionalExportSuccess(runOutput: RunOutput)
 func handleAdditionalExportError(error: Error)


ManualTokenisationAddSentButtonView
     private func flashSuccess()

 ChooseInputFileExtractedView
 processImportAttempt(result: Result<[URL], any Error>)
 
 
 
 //constrainedPickerForLangView
     availableLanguages: [Language]
     archCondition: Bool
     tbCondition: Bool
     func updateLangAndTB()
     func updateSelectedModel()
     func updateSelectedLanguage()
     
  // ConstrainedPickerForTBView
  availableTreebanks: [Language.Treebank]
 isSelectedTBavailable: Bool
  func updateSelectedTB()
 
// MatchDetectToggleView
  func updateSelectedLang(oldValue: Bool, newValue: Bool)
  func updateInputFileType(_ oldValue: Bool, _ newValue: Bool)
 
 ComparisonGridRowBodyView
 var annotations: [String]
 
 // FileNameInputSectionView
 func getFullURL(in folderURL: URL) -> URL
 }
 
 
//ManualTokenisationAddSentButtonView
     private func flashSuccess()
 
RunOutputDetailView{
     func runXMLWriter()  throws -> URL?
     func makeSentDictionary(runs: [RunOutput], safeHeaderAttribs: XmlHeaderAttribs,processingStatus: ProcessingStatus )-> String
     func processOneToken(token: Token, toksInCurrentSent: Dictionary<String,ConsolidatedToken>, runDesc: String) -> ConsolidatedToken
     func processOneSentence(sentToTokDict: Dictionary<String,[String:ConsolidatedToken]>, sent: Sentence, runDesc: String) -> (Dictionary<String,ConsolidatedToken>, String)
 
 RunOutputDetailView{
     func runXMLWriter()  throws -> URL?
    func makeSentDictionary(runs: [RunOutput], safeHeaderAttribs: XmlHeaderAttribs,processingStatus: ProcessingStatus )-> String
 
 extension RunOutputSwipeButtonSectionView {

     func addRemoveForComparison(run: RunOutput)
     func makeRunLabel(run: RunOutput, num: Int) -> String

 }
 
RunOutputView {
     func safelyProcessRunURL(selectedURL: URL)

 extension SetDefaultsColorPickerView{
     
     func color(_ data: Binding<Data>, name: String, fallback: Color) -> Binding<Color> {
         Binding(
             get: { stored(data.wrappedValue)?.color ?? fallback },
             set: { newColor in
                 let keptName = stored(data.wrappedValue)?.name  ?? name
                 data.wrappedValue = (try? JSONEncoder().encode(StoredColor(newColor, name: keptName)))
                 ?? data.wrappedValue
             }
         )
     }
     func stored(_ data: Data) -> StoredColor? {
         try? JSONDecoder().decode(StoredColor.self, from: data)
     }
     func label(_ data: Data, _ defaultName: String) -> String {
         stored(data)?.name ?? defaultName
     }

     
 }

 
 
 */
    




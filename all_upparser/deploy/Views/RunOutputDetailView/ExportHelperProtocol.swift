//
//  RunOutputExportHelper.swift
//  Tagger
//
//  Created by Adam on 01/12/2026.
//

import Foundation
import SwiftUI

protocol ExportHelper {
    // since model == class, get gets the reference, so we can read ; and since we have a class, mutating changes what's stored at the referenced address rather than the model
    // if model were a struct, we could still get, but mutate would change the value in the struct, and would fail, as get can't rebind to a different object
    var model: AppModel { get }
    var alertMessage: String? { get nonmutating set }
    var hasAppeared: Bool { get nonmutating set }
    var fileToView: URL? {get nonmutating set }
    }

extension ExportHelper {
    
    var exportFormatShowCases: [ExportFormat]{
        ExportFormat.allCases.filter { format in
            format != model.myConfig.exportConfig.selectedExportFormat
        }
    }

    func handleExportError(error: Error){
        switch error {
            case let exportError as PipelineError.ExportError:
                alertMessage = exportError.errorDescription
            default:
                alertMessage = error.localizedDescription
        }
    }

    // coordinate an additional export
    func coordinateAdditionalExports(run: RunOutput, additionalExportFormat: ExportFormat,processingStatus: ProcessingStatus){
        do {
            let runOutput = try additionalExportRunner(
                run: run,
                additionalExportFormat: additionalExportFormat,
                processingStatus: model.myConfig.progressConfig.processingStatus
            )
            processAdditionalExportSuccess(runOutput: runOutput)
        } catch {
            handleExportError(error: error)
        }
    }

    /// Re-assign default bookmark URL back to the config instance to reset dir
    func setOutputDirTo(_ dir: ResetDirOption) {
        switch dir {
            case .defaultvalue:
                model.myConfig.exportConfig.targetFolderURL = PipelineServices.ExporterService.resolveDefaultBookmark()
            case .sandbox:
                model.myConfig.exportConfig.targetFolderURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        }
    }
    
    func processFolderChange(result : Result<[URL], any Error>){
        switch result {
        case .success(let urls):
            if let url = urls.first {
                // Gain security access to folder
                if url.startAccessingSecurityScopedResource() {
                    model.myConfig.exportConfig.targetFolderURL = url
                }
            }
        case .failure(let error):
            print("Folder selection error: \(error.localizedDescription)")
        }
    }
    
    /// actually do the exporting here
    func additionalExportRunner(
        run: RunOutput,
        additionalExportFormat: ExportFormat,
        processingStatus: ProcessingStatus
    ) throws -> RunOutput {
        @Bindable var model = model
        var newRunNumber: Int = model.mainViewParams.runNum
        newRunNumber += 1
        model.mainViewParams.runNum = newRunNumber
        
        let exportContent = TaggerConfig.ExportConfig.GeneralOutputMakingWorkflow.makeExportContent(
            headers: run.runMetas.safeHeaderAttribs,
            sents: run.runData.sents,
            exportFormat: additionalExportFormat,
            includeConllSentText: run.runMetas.includeConllSentText,
            processingStatus: processingStatus
        )
        guard !exportContent.isEmpty else {
            print("throw @213")
            throw PipelineError.ExportError.makeExportContentError
        }
        let runData = RunData(
            runID: run.runID,
            sents: run.runData.sents,
            exportContent: exportContent
        )
        let additionalExportParams = AdditionalExportParams(exportFormat: additionalExportFormat, includeConllSentText: run.runMetas.includeConllSentText
        )
        let pipelineRequestForAdditional = PipelineBuildRequest(
            languageCode: Language(rawValue: run.runMetas.lang) ?? Language.FR,
            base: ModelArchitecture(rawValue: run.runMetas.safeHeaderAttribs.modelArchitecture) ?? ModelArchitecture.cnnBiLSTM,
            treebank: Language.Treebank(rawValue: run.runMetas.treebank) ?? Language.Treebank.frTB1
        )
        let runMetas = TaggerConfig.ExportConfig.WritingWorkflow.saveFileToChosenLocation(
            myConfig: model.myConfig,
            exportContent: exportContent,
            pipelineRequest: pipelineRequestForAdditional,
            runID: run.runID,
            processingStatus: model.myConfig.progressConfig.processingStatus,
            additional: additionalExportParams
        )
        let runOutput = RunOutput(num: newRunNumber, runID: run.runID, runData: runData, runMetas: runMetas)
        return runOutput
    }
    
    // process successful exports
    func processAdditionalExportSuccess(runOutput: RunOutput){
        if let hasURL = runOutput.runMetas.savedURL{
            model.runOutputFileList.append(
                OutputFileListHelper(
                    id: UUID(),
                    runID: runOutput.runMetas.runID,
                    url: hasURL
                )
            )
        }
        model.allRunOutputs.append(runOutput)
    }
    // handle errors
    func runOutputOnAppearActions(run: RunOutput){
       if hasAppeared == false{
           hasAppeared = true
           if let hasURL = run.runMetas.savedURL{
               model.runOutputFileList.append(
                   OutputFileListHelper(
                       id: UUID(),
                       runID: run.runMetas.runID,
                       url: hasURL
                   )
               )
               fileToView = hasURL
           }
       }
   }
}

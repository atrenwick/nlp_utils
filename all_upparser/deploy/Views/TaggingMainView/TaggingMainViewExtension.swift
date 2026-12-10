//
//  MainTaggingViewExtension.swift
//  Tagger
//
//  Created by Adam on 28/11/2026.
//
import SwiftUI

@Observable
class MainViewUIParams{
    var buttonColor1: Color = .yellow
    var buttonColor2: Color = .orange
    
}

protocol MainTagProcessViewHelper{
    var model: AppModel { get }
    var mainViewUIParams: MainViewUIParams { get }
}

extension MainTagProcessViewHelper{
    // MARK: calculated properties
    
    var bigButtonColor: Color {
        if model.pipelineCache.isLive{
            return mainViewUIParams.buttonColor1
        } else {
            return mainViewUIParams.buttonColor2
        }
    }
    //MARK: functions
    func loadButtonColours(){
        @AppStorage("buttonColor1Default") var buttonColor1DefaultData = Data()
        @AppStorage("buttonColor2Default") var buttonColor2DefaultData = Data()

        if let saved = try? JSONDecoder().decode(StoredColor.self, from: buttonColor1DefaultData){
            mainViewUIParams.buttonColor1 = saved.color
        }
        if let saved = try? JSONDecoder().decode(StoredColor.self, from: buttonColor2DefaultData){
            mainViewUIParams.buttonColor2 = saved.color
        }
    }
}

struct RetokHelper{
    let allSents: [HashableSentence]
    let currentStatus: String
}

struct ProcessingRunHelper{
    let allSents: [HashableSentence]
    let pipeline: PipelineHelper
    let pipelineRequest: PipelineBuildRequest
    let requestedOffset: Int
}

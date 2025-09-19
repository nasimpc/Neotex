module Main where

import System.Environment (getArgs)
import Control.Concurrent.MVar (newMVar, MVar)
import Network.Wai.Handler.Warp (run)
import Sentiment.Server (app)
import Sentiment.Model (Model, initModel)
import Sentiment.Storage (loadModel, loadVocab)

main :: IO ()
main = do
  args <- getArgs
  let dataPath = if null args then "./aclImdb" else head args

  maybeModel <- loadModel
  model <- case maybeModel of
    Just m  -> putStrLn "Loaded existing model." >> pure m
    Nothing -> do
        putStrLn "Initialized new model."
        putStrLn "build: tuned-10min-10gb-cpu"
        initModel

  vocab <- loadVocab
  state <- newMVar (model, vocab, dataPath)
  putStrLn "Server running at http://0.0.0.0:8080"
  run 8080 (app state)

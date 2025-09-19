module Sentiment.Storage where

import System.Directory (doesFileExist)
import qualified Data.Text as T
import qualified Data.Text.IO as TIO
import Torch
import Torch.Serialize
import Sentiment.Model (Model(..))
import Torch.NN (Linear(..))

modelPath :: FilePath
modelPath = "sentiment.pt"

vocabPath :: FilePath
vocabPath = "vocab.txt"

-- Save weights and biases per MLP layer
saveModel :: Model -> IO ()
saveModel (MLP l1 l2 l3) = do
  let tensors =
        [ toDependent (weight l1), toDependent (bias l1)
        , toDependent (weight l2), toDependent (bias l2)
        , toDependent (weight l3), toDependent (bias l3)
        ]
  save tensors modelPath

loadModel :: IO (Maybe Model)
loadModel = do
  exists <- doesFileExist modelPath
  if not exists
    then pure Nothing
    else do
      ts <- load modelPath
      case ts of
        [w1,b1,w2,b2,w3,b3] -> do
          w1i <- makeIndependent w1
          b1i <- makeIndependent b1
          w2i <- makeIndependent w2
          b2i <- makeIndependent b2
          w3i <- makeIndependent w3
          b3i <- makeIndependent b3
          pure (Just (MLP (Linear w1i b1i) (Linear w2i b2i) (Linear w3i b3i)))
        _ -> pure Nothing

saveVocab :: [T.Text] -> IO ()
saveVocab vocab = TIO.writeFile vocabPath (T.unlines vocab)

loadVocab :: IO [T.Text]
loadVocab = do
  exists <- doesFileExist vocabPath
  if exists
    then do
      t <- TIO.readFile vocabPath
      pure (T.lines t)
    else pure (replicate 10000 T.empty)

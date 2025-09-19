{-# LANGUAGE DataKinds #-}
{-# LANGUAGE TypeApplications #-}
{-# LANGUAGE TypeOperators #-}
{-# LANGUAGE OverloadedStrings #-}

module Sentiment.Server (app) where

import Servant
import Network.Wai (Application)
import Control.Concurrent.MVar (MVar, readMVar, modifyMVar)
import Control.Monad.IO.Class (liftIO)
import Control.Exception (try, SomeException, displayException)
import Data.Proxy (Proxy(..))
import Data.Text (Text)
import Torch hiding (take)

import Sentiment.API
import Sentiment.Model
import qualified Sentiment.Model as M
import Sentiment.Data (tokenize, buildVocab, vectorize, loadReviews, labelToIndex)
import Sentiment.Storage (saveModel, saveVocab)

server :: MVar (Model, [Text], FilePath) -> Server SentimentAPI
server state = predictH :<|> trainH
  where
    predictH :: Text -> Handler Sentiment
    predictH txt = do
      (model, vocab, _) <- liftIO $ readMVar state
      let tokens = tokenize txt
      pure (predict model vocab tokens)

    trainH :: Handler String
    trainH = do
      (model, _oldVocab, dataPath) <- liftIO $ readMVar state
      resE <- (liftIO $ try @SomeException $ do
        reviews <- loadReviews dataPath
        let tokenized = map (tokenize . fst) reviews
            vocab     = buildVocab tokenized
            dataset   = map (\(txt, lab) -> (vectorize vocab (tokenize txt), labelToIndex lab)) reviews
        -- DEBUG: check first batch for shape and min/max labels
        let (xb0, yb0) = head (Prelude.take 1 (M.batches 64 dataset))
        let shX = shape xb0
        let ysList = (asValue (toType Int64 yb0) :: [Int])
        let minY = minimum ysList
        let maxY = maximum ysList
        putStrLn ("TRAIN batch x shape: " ++ show shX)
        putStrLn ("TRAIN batch y min/max: " ++ show (minY, maxY))
        trained <- M.trainModel model dataset
        saveModel trained
        saveVocab vocab
        -- Update shared state with the new model and vocab
        modifyMVar state (\(_,_,p) -> pure ((trained, vocab, p), ()))
        pure "Model trained and saved."
        )
      case resE of
        Left e   -> pure ("Training failed: " ++ displayException e)
        Right msg -> pure msg

app :: MVar (Model, [Text], FilePath) -> Application
app s = serve (Proxy :: Proxy SentimentAPI) (server s)

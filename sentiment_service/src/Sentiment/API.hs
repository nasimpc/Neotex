{-# LANGUAGE DataKinds #-}
{-# LANGUAGE TypeOperators #-}
{-# LANGUAGE DeriveGeneric #-}
{-# LANGUAGE TypeApplications #-}
{-# LANGUAGE OverloadedStrings #-}

module Sentiment.API where

import Servant
import Data.Text (Text)
import GHC.Generics
import Data.Aeson

data Sentiment = Positive | Negative
  deriving (Show, Generic)

instance ToJSON Sentiment
instance FromJSON Sentiment

type SentimentAPI =
       "predict" :> ReqBody '[JSON] Text :> Post '[JSON] Sentiment
  :<|> "train"   :> Post '[JSON] String

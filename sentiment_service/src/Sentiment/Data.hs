{-# LANGUAGE TupleSections #-}
module Sentiment.Data where

import Data.Text (Text)
import qualified Data.Text as T
import qualified Data.Text.IO as T
import qualified Data.List as L
import Data.Char (isAlphaNum)
import Data.Maybe (mapMaybe, fromMaybe)
import System.FilePath
import System.Directory
import Sentiment.API
import Torch hiding (take, max)

-- Label encoding
labelToIndex :: Sentiment -> Int
labelToIndex Positive = 1
labelToIndex Negative = 0

-- Tokenization
tokenize :: Text -> [Text]
tokenize = map T.toLower . filter (not . T.null) . T.words . T.map (\c -> if isAlphaNum c then c else ' ')

-- Vocab
vocabSize :: Int
vocabSize = 10000

reviewLimit :: Int
reviewLimit = 10000

buildVocab :: [[Text]] -> [Text]
buildVocab =
  take vocabSize . map head . reverse . L.sortOn length . L.group . L.sort . concat

-- element Index with default 0
elemIndex :: Eq a => a -> [a] -> Int
elemIndex x xs = fromMaybe 0 (x `L.elemIndex` xs)

-- Vectorize tokens in TF vectors
vectorize :: [Text] -> [Text] -> Tensor
vectorize vocab tokens =
  let indices :: [Int]
      indices = mapMaybe (`L.elemIndex` vocab) tokens
      counts :: [Float]
      counts = [ fromIntegral (length (filter (== i) indices)) | i <- [0 .. vocabSize - 1] ]
      total :: Float
      total = Prelude.max 1 (sum counts)
      tf = map (\c -> c / total) counts
  in asTensor tf

-- Load IMDB reviews
loadReviews :: FilePath -> IO [(Text, Sentiment)]
loadReviews baseDir = do
  let posDir = baseDir </> "train" </> "pos"
      negDir = baseDir </> "train" </> "neg"
  posFiles <- take reviewLimit <$> listDirectory posDir
  negFiles <- take reviewLimit <$> listDirectory negDir
  pos <- mapM (\f -> (,Positive) <$> T.readFile (posDir </> f)) posFiles
  neg <- mapM (\f -> (,Negative) <$> T.readFile (negDir </> f)) negFiles
  return (pos ++ neg)
